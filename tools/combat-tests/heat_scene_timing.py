def mapped_frame(row,frame):
    return next((i+frame-f for i,f in enumerate(row['sourceFrames'])if 0<=frame-f<1),None)

def cmn_contacts(row,scene):
    result=[]
    for node in scene['nodes']:
        if 'damage'not in node or node['role']!='victim':continue
        frame=node['element']['start'];index=mapped_frame(row,frame)
        if index is not None:result.append({'sourceFrame':frame,'atMs':index/30*1000,'weight':node['damage']['damage'],'node':node['offset']})
    return sorted(result,key=lambda r:r['atMs'])

def cmn_events(row,scene):
    result=[]
    for node in scene['nodes']:
        if not any(k in node for k in ['sound','damage','particle']):continue
        frame=node['element']['start'];index=mapped_frame(row,frame);event={'node':node['offset'],'name':node['name'],'role':node['role'],'bone':node.get('bone'),'sourceFrame':frame,'kind':'sound'if 'sound'in node else'damage'if 'damage'in node else'particle'}
        if index is None:event['omitted']='outside retained source frames'
        else:event['atMs']=index/30*1000
        for key in ['sound','damage','particle']:
            if key in node:event[key]=node[key]
        result.append(event)
    return sorted(result,key=lambda r:(r['sourceFrame'],r['node']))

def impact_node(row,scene,contact):
    candidates=[]
    for node in scene['nodes']:
        if 'particle'not in node or node['role']!='victim'or not node['name'].startswith(('YAb','YAc','XXo')):continue
        frame=node['element']['start'];delta=frame-contact['sourceFrame']
        if -2<=delta<=12 and mapped_frame(row,frame)is not None:candidates.append((abs(delta),frame,node['offset'],node))
    return min(candidates,key=lambda v:v[:3])[-1]if candidates else None
