from rooms_extra import *
from bake_cove import export
if __name__=='__main__':
 hall()
 living()
 kitchen()
 reading()
 bedroom()
 studio()
 if os.environ.get('PLAN')=='1':
  (ROOT/'game/house/plan.gd').write_text('extends RefCounted\nconst DATA = '+json.dumps(PLAN,ensure_ascii=False,indent=1,default=float)+'\n',encoding='utf8')
  sys.exit()
 export("cove",int(os.environ.get('RAYS','12')))
