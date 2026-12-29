package py.karaokevideo;

import java.util.Arrays;
import viewpoint.api.Addon;
import viewpoint.api.AddonContext;
import viewpoint.api.AddonFiles;
import viewpoint.api.AddonRender;
import viewpoint.api.Registration;
import viewpoint.api.lua.LuaExport;
import viewpoint.api.render.*;

/** Plays a silent, indexed cache through Viewpoint. FFmpeg only runs offline. */
public final class KaraokeVideo implements Addon, DrawCallback {
    private static final int WIDTH = 640, HEIGHT = 360;
    private static KaraokeVideo instance;
    private AddonFiles files;
    private AddonRender render;
    private Registration draws;
    private int request;
    private double duration;
    private byte[] data;
    private int[] offsets;
    private int lastIndex;

    // Viewpoint's file callbacks and picture decoding run on the main thread.
    // Only the render callback may use the GPU.
    private volatile int[] pixels;
    private volatile boolean failed;
    private volatile int idle;
    private int[] uploaded;
    private GpuProgram program;
    private GpuTexture texture;

    @Override public void enable(AddonContext context) {
        files = context.files();
        render = context.render();
        draws = render.draw(DrawPoint.FINAL, this);
        instance = this;
    }

    @Override public void disable() {
        if (instance == this) instance = null;
        clear();
        if (draws != null) draws.close();
        draws = null;
        // Viewpoint owns and frees the registered GPU resources on unload.
        files = null;
        render = null;
    }

    @LuaExport public static boolean prepare(double slot, double durationMs) {
        KaraokeVideo player = instance;
        if (player == null) return false;
        player.clear();
        if (!(durationMs > 0 && durationMs <= 60000)) return false;
        String file = slot == 4 ? "slot4.bin" : slot == 5 ? "slot5.bin" : slot == 6 ? "slot6.bin" : null;
        if (file == null) return false;
        player.duration = durationMs;
        int token = player.request;
        player.files.read(file).then(bytes -> {
            if (player.request == token) player.load(bytes);
        }).otherwise(error -> {
            if (player.request == token) player.clear();
        });
        return true;
    }

    @LuaExport public static boolean seek(double elapsedMs) {
        return instance != null && instance.show(elapsedMs);
    }

    @LuaExport public static void stop() {
        if (instance != null) instance.clear();
    }

    private void clear() {
        request++;
        pixels = null;
        data = null;
        offsets = null;
        lastIndex = -1;
        failed = false;
    }

    private static int number(byte[] bytes, int pos) {
        return (bytes[pos] & 255) << 24 | (bytes[pos+1] & 255) << 16 |
               (bytes[pos+2] & 255) << 8 | (bytes[pos+3] & 255);
    }

    // Cache v1 has an eight-byte header and length-prefixed JPEG frames.
    private void load(byte[] bytes) {
        if (bytes == null || bytes.length < 8 || bytes.length > 16777216 || number(bytes, 0) != 0x50594b31) return;
        int count = number(bytes, 4);
        if (count < 1 || count > 960) return;
        int[] index = new int[count];
        int cursor = 8;
        for (int i = 0; i < count; i++) {
            if (cursor + 4 > bytes.length) return;
            int n = number(bytes, cursor);
            cursor += 4;
            if (n < 4 || n > 262144 || cursor + n > bytes.length ||
                bytes[cursor] != -1 || bytes[cursor+1] != -40 ||
                bytes[cursor+n-2] != -1 || bytes[cursor+n-1] != -39) return;
            index[i] = cursor;
            cursor += n;
        }
        if (cursor != bytes.length) return;
        data = bytes;
        offsets = index;
    }

    private boolean show(double ms) {
        if (failed || !(ms >= 0 && ms < duration)) {
            clear();
            return false;
        }
        if (data == null) return false;
        idle = 0;
        int i = Math.min(offsets.length - 1, (int) (ms * offsets.length / duration));
        if (i == lastIndex) return pixels != null;
        try {
            int pos = offsets[i];
            Picture picture = render.picture(Arrays.copyOfRange(data, pos, pos + number(data, pos-4)));
            if (picture.width() == WIDTH && picture.height() == HEIGHT) {
                pixels = picture.argb();
                lastIndex = i;
                return true;
            }
        } catch (RuntimeException invalidPicture) {
            // A stale or incomplete cache is optional. Leave the live stage visible.
        }
        clear();
        return false;
    }

    private static final String VERTEX = """
        #version 330 core
        out vec2 uv;
        void main() {
            vec2 p = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
            uv = vec2(p.x, 1.0 - p.y);
            gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
        }
        """;
    private static final String FRAGMENT = """
        #version 330 core
        in vec2 uv;
        uniform sampler2D clipImage;
        uniform vec2 fit;
        out vec4 color;
        void main() {
            vec2 p = (uv - 0.5) * fit + 0.5;
            if (any(lessThan(p, vec2(0))) || any(greaterThan(p, vec2(1)))) color = vec4(0,0,0,1);
            else color = texture(clipImage, p);
        }
        """;

    @Override public void draw(DrawContext frame) {
        int[] current = pixels;
        if (current == null || failed || idle > 240) {
            uploaded = null;
            if (texture != null) texture.close();
            texture = null;
            return;
        }
        idle++;
        try {
            Gpu gpu = frame.gpu();
            if (program == null) program = gpu.program(VERTEX, FRAGMENT);
            if (texture == null) texture = gpu.texture(WIDTH, HEIGHT);
            if (current != uploaded) {
                texture.upload(current);
                uploaded = current;
            }
            float ratio = (float) frame.width() * HEIGHT / (frame.height() * WIDTH);
            program.set("fit", Math.max(1f,ratio), Math.max(1f,1f/ratio)).texture("clipImage", 0, texture);
            gpu.fullscreen(program);
        } catch (RuntimeException unavailable) {
            failed = true;
        }
    }
}
