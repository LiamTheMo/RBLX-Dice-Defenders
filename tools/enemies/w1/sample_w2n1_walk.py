import bpy
from pathlib import Path
scene=bpy.context.scene
obj=bpy.data.objects['TongueFiendRig']
obj.animation_data_create().action=bpy.data.actions['W2N1_TongueFiend_Walk']
start,end=map(int,obj.animation_data.action.frame_range)
vals={b.name:[] for b in obj.pose.bones}
for f in range(start,end+1):
 scene.frame_set(f)
 for b in obj.pose.bones:
  t,q=b.matrix_basis.to_translation(),b.matrix_basis.to_quaternion()
  vals[b.name]+=[-t.x,t.y,-t.z,-q.x,q.y,-q.z,q.w]
def fmt(x): return ('%.4f'%x).rstrip('0').rstrip('.') or '0'
lines=['-- Sampled from the supplied Tongue Fiend walk.','return {','\tStride = 3.001,',f'\tFrames = {end-start+1},','\tJoints = {']
lines += ['\t\t["'+n+'"] = { '+', '.join(fmt(v) for v in vs)+' },' for n,vs in sorted(vals.items())]
lines += ['\t},','}']
Path(r'C:/Users/asus/Projects/Roblox/RBLX-Dice-Defenders/src/client/Controllers/BossWalkData/TongueFiend.luau').write_text('\n'.join(lines)+'\n',encoding='utf8')
print('WALK',start,end,len(vals))
