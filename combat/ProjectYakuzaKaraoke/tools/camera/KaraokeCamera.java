package py.karaoke;

import viewpoint.api.Addon;
import viewpoint.api.AddonCamera;
import viewpoint.api.AddonContext;
import viewpoint.api.Registration;
import viewpoint.api.camera.CameraClaim;
import viewpoint.api.camera.ViewControl;
import viewpoint.api.lua.LuaExport;
import viewpoint.api.view.ViewListener;
import viewpoint.api.view.ViewMode;
import viewpoint.api.view.ViewState;

/** Viewpoint owns the temporary mode override and restores the player's view on close. */
public final class KaraokeCamera implements Addon, ViewListener {
    private static KaraokeCamera instance;
    private AddonCamera cameras;
    private Registration frames;
    private CameraClaim camera;
    private ViewControl view;
    private int idleFrames;

    @Override public void enable(AddonContext context) {
        cameras = context.camera();
        frames = context.view().listen(this);
        instance = this;
    }

    @Override public void disable() {
        if (instance == this) instance = null;
        release();
        if (frames != null) frames.close();
        frames = null;
        cameras = null;
    }

    @Override public void onFrame(ViewState state) {
        // A Lua reload or interrupted action must not strand the player in a fixed shot.
        if (camera != null && ++idleFrames > 240) release();
    }

    @LuaExport
    public static boolean pose(double x, double y, double z, double yaw, double pitch, double fov) {
        return instance != null && instance.place(x, y, z, yaw, pitch, fov);
    }

    @LuaExport
    public static void stop() {
        if (instance != null) instance.release();
    }

    private boolean place(double x, double y, double z, double yaw, double pitch, double fov) {
        try {
            if (camera == null) {
                camera = cameras.claim(false);
                view = cameras.view();
            }
            if (camera.held() && view.held()) {
                view.request(ViewMode.THIRD_PERSON);
                camera.pose(x, y, z, yaw, pitch, 0).fov(fov);
                idleFrames = 0;
                return true;
            }
        } catch (RuntimeException unavailable) {
            // Viewpoint may be unloading or another addon may hold the camera.
        }
        release();
        return false;
    }

    private void release() {
        if (camera != null) camera.close();
        if (view != null) view.close();
        camera = null;
        view = null;
    }
}
