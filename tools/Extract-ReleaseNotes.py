from pathlib import Path
import argparse,re

def version_notes(source,version):
    tag=version if version.startswith('v')else 'v'+version
    if not re.fullmatch(r'v\d+(?:\.\d+){0,2}',tag):raise ValueError('Invalid release version: '+version)
    headings=list(re.finditer(r'^#\s+(v\d+(?:\.\d+){0,2})[ \t]*\r?$',source,re.M))
    selected=[i for i,h in enumerate(headings)if h[1]==tag]
    if len(selected)!=1:raise ValueError('Expected exactly one release section for '+tag)
    index=selected[0];start=headings[index].end();end=headings[index+1].start()if index+1<len(headings)else len(source)
    body=source[start:end].strip()
    if not body:raise ValueError('Empty release section for '+tag)
    return body+'\n'

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--source',type=Path,required=True);parser.add_argument('--version',required=True);parser.add_argument('--output',type=Path,required=True);args=parser.parse_args()
    body=version_notes(args.source.read_text(encoding='utf-8-sig'),args.version)
    if args.output.resolve()==args.source.resolve():raise ValueError('Release output must not overwrite the history')
    args.output.write_text(body,encoding='utf-8',newline='\n')
    print('Selected changelog for '+args.version+' ('+str(len(body))+' characters)')

if __name__=='__main__':main()
