"""Actual TOC and LoD payloads, portable API model; optional exact ZIP input."""
import importlib,os,posixpath,zipfile
from pathlib import Path

D=Path(__file__).resolve().parent
ENGINES=('lua51','luajit21')

def payload():
    archive=os.environ.get('MRF_WRATH_HELPER_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return {n:z.read(n)for n in z.namelist()}
    return {p.relative_to(D.parent/'Source').as_posix():p.read_bytes()for p in (D.parent/'Source').rglob('*')if p.is_file()}

def client(engine,standalone=False):
    lua=importlib.import_module('lupa.'+engine).LuaRuntime(unpack_returned_tuples=True)
    data=payload()
    lua.execute((D/'tests/cleu335.lua').read_text('utf-8'))
    lua.execute((D/'ui_mock.lua').read_text('utf-8'))
    lua.execute('''GUID={player='OBS',raid1='P1',raid2='P2'};Buffs={};Dead={};now=100
function UnitGUID(unit)return GUID[unit]end
function UnitName(unit)return unit end
function GetNumRaidMembers()return 2 end
function GetNumPartyMembers()return 0 end
function UnitIsDeadOrGhost(unit)return Dead[GUID[unit]]or false end
function UnitIsGhost()return false end
function UnitIsConnected()return true end
function UnitAffectingCombat()return true end
function GetPartyAssignment(_,unit)return GUID[unit]=='P1'end
function UnitGroupRolesAssigned(unit)return GUID[unit]=='P1'and'TANK'or'DAMAGER'end
function UnitDetailedThreatSituation(unit)return true,GUID[unit]=='P1'and 3 or 1 end
function UnitBuff(unit,index)local a=Buffs[GUID[unit]];a=a and a[index];if a then return unpack(a,1,a.n or 11)end end
function SendChatMessage()error('No communication in regression VM')end
function debugprofilestop()return now*1000 end
''')
    if standalone:lua.execute('ElvUI=nil;DBM=nil;LibStub=nil')
    loaded=set()
    def loadfile(name):
        text=data[name].decode('utf-8-sig')
        if name.endswith('.toc'):
            for entry in text.splitlines():
                if entry.strip()and not entry.lstrip().startswith('#'):
                    loadfile(posixpath.normpath(posixpath.dirname(name)+'/'+entry.strip().replace('\\','/')))
        else:lua.execute(text)
    def loadaddon(name):
        name=str(name)
        if name in loaded:return True,None
        toc=name+'/'+name+'.toc'
        if toc not in data:return None,'MISSING'
        loadfile(toc);loaded.add(name);return True,None
    lua.globals().LoadAddOn=loadaddon
    loadaddon('Mortoizes_RaidFails')
    lua.execute('''M=MortoizesRaidFails
function Npc(id)return string.format('0xF130%06X000001',id)end
function Fresh(boss)
 M:InitializeStore({}, {},now)
 assert(M:Start({boss=boss,name=boss,observer='OBS',epoch=1000,mode=4,roster={P1='One',P2='Two',OBS='Observer'}},now-1))
end
function TankPull()
 assert(M:EnsureRaidPack('ICC'))
 local pack=M.raidPacks.ICC
 for id,spec in pairs(pack.mechanicRules)do if spec.kind=='TANK'and not spec.tankNPC then
  for spell,rule in pairs(pack.damageRules)do if rule==id then
   TankRule,TankSpell=id,spell
   for npc in pairs(spec.sources)do SourceGUID=Npc(npc);break end
   GUID.target=SourceGUID;GUID.raid1='P1';GUID.raid2='P2'
   Fresh(M.rules[id].boss);return
  end end
 end end
 error('No actual tank damage rule')
end
function Damage()
 M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',42,'SPELL_DAMAGE',SourceGUID,'Boss',0,'P1','One',0,TankSpell,'Damage',4,100,-1,4,0,0,0,false,false,false)
end
function SwapPull()
 local old=M.db.current;M:End('WIPE',now);M:Finalize(now+3)
 now=now+4;assert(M:Start({boss=old.boss,observer='OBS',epoch=2000,roster={P1='One',P2='Two',OBS='Observer'}},now-1))
 return old,M.db.current
end
function Canon(v)
 if type(v)=='number'and v~=v then return'number:nan'end
 if type(v)=='table'then local rows={};for k,x in pairs(v)do rows[#rows+1]=Canon(k)..'='..Canon(x)end;table.sort(rows);return'{'..table.concat(rows,';')..'}'end
 return type(v)..':'..tostring(v)
end
function Capture(...)return{n=select('#',...),...}end
function EqualTuple(a,b)
 assert(a.n==b.n,'arity changed')
 for i=1,a.n do assert(rawequal(a[i],b[i]),'tuple field changed at '..i)end
end
function NativePacket(a)
 local t={a[1],a[2],false,a[3],a[4],a[5],0,a[6],a[7],a[8],0,n=a.n+3}
 for i=9,a.n do t[i+3]=a[i]end
 return t
end
function Provider(profile,a)
 GetterCalls=0;local native=NativePacket(a)
 if profile=='legacy'then CombatLogGetCurrentEventInfo=nil;C_CombatLog=nil;return end
 CombatLogGetCurrentEventInfo=function()
  GetterCalls=GetterCalls+1
  if profile=='throw'then error('model native failure')end
  if profile=='empty'then return end
  if profile=='stale'then native[1]=a[1]+1 end
  if profile=='partial'then return unpack(native,1,native.n-1)end
  if profile=='malformed'then native[3]=0 end
  return unpack(native,1,native.n)
 end
end
function RoutePacket(kind,spell,source,dest,extra)
 if kind=='SWING_DAMAGE'then return Capture(42,kind,source,'Source',0,dest,'Target',0,100,-1,1,0,0,0,false,false,false)end
 if kind=='SWING_MISSED'then return Capture(42,kind,source,'Source',0,dest,'Target',0,'MISS')end
 if kind=='UNIT_DIED'then return Capture(42,kind,source,'Source',0,dest,'Target',0)end
 local first=100
 if kind:find('AURA',1,true)then first='DEBUFF'elseif kind:find('MISSED',1,true)then first='MISS'
 elseif kind=='SPELL_INTERRUPT'or kind=='SPELL_DISPEL'or kind=='SPELL_STOLEN'then first=extra or 133 end
 return Capture(42,kind,source,'Source',0,dest,'Target',0,spell,'Spell',4,first,-1,4,0,0,0,false)
end
function AllRoutes()
 local rows={};local keys={}
 for key in pairs(M.raidModules)do keys[#keys+1]=key end;table.sort(keys)
 for _,key in ipairs(keys)do
  assert(M:EnsureRaidPack(key));local pack=M.raidPacks[key]
  for spell,id in pairs(pack.damageRules)do
   for _,kind in ipairs({'SPELL_DAMAGE','SPELL_PERIODIC_DAMAGE','SPELL_MISSED','SPELL_PERIODIC_MISSED'})do
    rows[#rows+1]={key=key,id=id,kind=kind,spell=spell}
   end
  end
  for route,ids in pairs(pack.researchRoutes)do
   local kind,spell=route:match('^(.*):(%d+)$')
   for _,id in ipairs(ids)do rows[#rows+1]={key=key,id=id,kind=kind,spell=tonumber(spell)}end
  end
  for _,route in ipairs(pack.specialRoutes)do
   for extra in pairs(route.extraSpells)do rows[#rows+1]={key=key,id=route.rule,kind=route.event,spell=133,extra=extra}end
  end
 end
 return rows
end
function RunRoute(route,profile)
 local pack=M.raidPacks[route.key];local rule=M.rules[route.id]
 local source=rule.participant=='source'and'P1'or Npc(rule.sourceNPC or 99999)
 local spec=pack.mechanicRules[route.id]
 if spec and spec.sources and rule.participant~='source'then for id in pairs(spec.sources)do source=Npc(id);break end end
 local dest=pack.destinationNPC[route.id]and Npc(pack.destinationNPC[route.id])or'P1'
 GUID.raid1,GUID.raid2,GUID.target='P1','P2',source;Fresh(rule.boss)
 local args=RoutePacket(route.kind,route.spell,source,dest,route.extra);Provider(profile,args)
 M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(args,1,args.n))
 local found=false;for _,i in ipairs(M.db.current.incidents)do if i.rule==route.id then found=true;assert(i.verdict=='OBSERVATION'and i.review=='PENDING'and i.manualDecision==nil)end end
 assert(found,'route failed '..route.id..':'..route.kind);assert(M:Preview(M.db.current).total==0 and not M:Preview(M.db.current).eligible)
 return Canon(M.db.current),GetterCalls
end
''')
    return lua
