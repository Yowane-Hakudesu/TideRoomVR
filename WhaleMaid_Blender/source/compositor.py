"""Self-contained native Blender simple drivers, no script trust required.
Rigid eyes, eyelid mesh and mouth each have their own independent mixer.
Use hidden scalar controls as shared denominators, to keep the data graph
small and make unrestricted key combinations safe.
"""
import bpy
from expressions import PRESETS,flush,BULK
BLINK=['Blink','Blink_L','Blink_R','SmileLids']
GAZE=['Look_L','Look_R','LookUp','LookDown']
MOUTH=['AA','EE','IH','OH','OU','LipsPress','Teeth','Purse','Quiver','SmileLip']
EXTRA=['Tears','Wet','BrowUp','BrowSad','BrowFrown','Puff','Blush','Glint']
MAIN=[n for n,c,kw in PRESETS if n not in BLINK+GAZE+MOUTH+EXTRA]
def path(n):
    if n.startswith('.'):return '["'+n+'"]'
    from rig import exprkey
    return 'pose.bones["Face"]["'+exprkey(n)+'"]'
def bind(fc,arm,names,expression=None,kind='SUM'):
    d=fc.driver;d.type='SCRIPTED' if expression else kind
    for i,n in enumerate(names):
        v=d.variables.new();v.name='p'+str(i);v.type='SINGLE_PROP'
        v.targets[0].id=arm;v.targets[0].data_path=path(n)
    if expression:d.expression=expression
    return d
def fold(arm,key,names,expression=None,kind='SUM'):
    arm[key]=0.
    return bind(arm.driver_add(path(key)),arm,names,expression,kind)
def warm(mat,arm):
    fold(arm,'.MioBase',MAIN)
    segments=[]
    for i in range(0,len(BULK),8):
        batch=list(BULK)[i:i+8];label='.MioPad'+str(i//8)
        fold(arm,label,batch,'+'.join('p%d*%.5f'%(j,BULK[k]) for j,k in enumerate(batch)))
        segments.append(label)
    fold(arm,'.MioPad',segments)
    fold(arm,'.MioWinks',BLINK[1:3],None,'MAX')
    fold(arm,'.MioLids',['Blink','SmileLids','.MioWinks'])
    fold(arm,'.MioLips',MOUTH)
    fold(arm,'.MioX',GAZE[:2])
    fold(arm,'.MioY',GAZE[2:])
    fold(arm,'.MioBrow',['BrowUp','BrowSad','BrowFrown'])
    fold(arm,'.MioTears',['Tears','Wet','Hurt','Sob','Cry'])
    # Compact expressions are deliberate. Blender's safe built-in driver
    # evaluator can evaluate these without running Python on file load.
    for j,zone in enumerate(['Cheeks','Bridge']):
        changes=[]
        for n,c,kw in PRESETS:
            v=flush(n,kw)[j]-(.18 if not j else 0)
            if abs(v)>.001:changes.append((n,v))
        chunks=[]
        for i in range(0,len(changes),10):
            group=changes[i:i+10]
            name='.Mio'+zone+str(i//10)
            fold(arm,name,[v[0] for v in group],'+'.join('p%d*(%.5f)'%(k,v[1]) for k,v in enumerate(group)))
            chunks.append(name)
        name='.Mio'+zone
        fold(arm,name,chunks)
        node=mat.node_tree.nodes['Mood'+zone]
        expression='min(.85,max(0.0,.126+(.18+p0/max(1,p1))*.518))' if not j else 'min(.56,max(0.0,p0/max(1,p1))**2*.54)'
        bind(node.outputs[0].driver_add('default_value'),arm,[name,'.MioBase'],expression)
def drive(arm,obj):
    layer=obj.get('Layer')
    for key in obj.data.shape_keys.key_blocks[1:]:
        name=key.name
        key.slider_min=0.;key.slider_max=1.
        fc=key.driver_add('value')
        if name in GAZE:
            bind(fc,arm,[name,'.MioX' if name in GAZE[:2] else '.MioY'],'p0/max(1,p1)')
        elif name in BLINK:bind(fc,arm,[name,'.MioLids'],'p0/max(1,p1)')
        elif name in MOUTH:bind(fc,arm,[name,'.MioLips'],'p0/max(1,p1)')
        elif name in ['Tears','Wet']:bind(fc,arm,[name,'.MioTears'],'p0/max(1,p1)')
        elif name in ['BrowUp','BrowSad','BrowFrown']:bind(fc,arm,[name,'.MioBrow'],'p0/max(1,p1)')
        elif name=='Puff':
            bind(fc,arm,[name,'.MioPad','.MioBase'],'min(1.0,p0+p1/max(1,p2))')
        elif name in EXTRA:bind(fc,arm,[name])
        elif layer=='Speech':
            bind(fc,arm,[name,'.MioBase','.MioLips'],'p0/max(1,p1)*max(0,1-p2)')
        elif layer=='Lids':
            bind(fc,arm,[name,'.MioBase','.MioLids'],'p0/max(1,p1)*max(0,1-p2)')
        elif obj.name.startswith('BROW'):
            bind(fc,arm,[name,'.MioBase','.MioBrow'],'p0/max(1,p1)*max(0,1-p2)')
        elif 'Tears' in obj.name or 'Reflection' in obj.name:
            bind(fc,arm,[name,'.MioBase','.MioTears'],'p0/max(1,p1,p2)')
        else:bind(fc,arm,[name,'.MioBase'],'p0/max(1,p1)')

