from pathlib import Path
from bundle import bundle
import json,zipfile
base=bundle()+Path('web/player.js').read_text()
def dump(o): return json.dumps(o,indent=2,ensure_ascii=False)
for name in ['phaser','playcanvas','cocos','rpgmaker','gamemaker']:
    folder=Path(name)
    s=(folder/'header.js').read_text() if name=='rpgmaker' else ''
    (folder/'KantiTiny.js').write_text(s+base+'\n'+(folder/'entry.js').read_text())
def event(code):
    return {'type':'BuiltinCommonInstructions::JsCode','inlineCode':code,'parameterObjects':'','useStrict':True,'eventsSheetExpanded':False}
def action(name,code,params=[]):
    return dict(description='Offline speech',fullName='Speak' if params else '',functionType='Action',group='',name=name,private=False,sentence='Speak _PARAM1_' if params else '',events=[event(code)],parameters=params,objectGroups=[])
speak="""const vars=runtimeScene.getVariables();
gdjs.kantiVoice?.stop();
gdjs.kantiVoice=globalThis.Kanti.attach(v=>vars.get('KantiLoudness').setNumber(v));
vars.get('KantiError').setString('');
gdjs.kantiVoice.speak(eventsFunctionContext.getArgument('Text')).catch(e=>vars.get('KantiError').setString(e.code||e.message));"""
param=dict(codeOnly=False,defaultValue='',description='Dialogue',longDescription='',name='Text',optional=False,supplementaryInformation='',type='string')
gd=dict(author='Kanti AI',category='Audio',description='English dialogue and mouth levels',extensionNamespace='',gdevelopVersion='5.5.0',fullName='Kanti Tiny',helpPath='',iconUrl='',name='KantiTiny',previewIconUrl='',shortDescription='Speak English offline',version='1.0.1',tags=['audio'],searchPhrases=[],authorIds=[],dependencies=[],eventsFunctions=[action('onFirstSceneLoaded',base),action('Speak',speak,[param])],eventsBasedBehaviors=[])
Path('gdevelop/KantiTiny.json').write_text(dump(gd))
files={}
files['plugin.js']="""{
 const S=globalThis.SDK, id='KantiTiny'
 const P=S.Plugins.KantiTiny=class extends S.IPluginBase {
  constructor(){
    super(id)
    S.Lang.PushContext('plugins.kantitiny')
    this._info.SetName(globalThis.lang('.name'))
    this._info.SetDescription(globalThis.lang('.description'))
    this._info.SetCategory('general')
    this._info.SetAuthor('Kanti AI')
    this._info.SetHelpUrl(globalThis.lang('.help-url'))
    this._info.SetIsSingleGlobal(true)
    this._info.SetRuntimeModuleMainScript('c3runtime/main.js')
    this._info.SetProperties([])
    S.Lang.PopContext()
  }
 }
 P.Register(id,P)
 S.Plugins.KantiTiny.Type=class extends S.ITypeBase {}
 S.Plugins.KantiTiny.Instance=class extends S.IInstanceBase {}
}"""
files['c3runtime/main.js']=base+"""
const P=globalThis.C3.Plugins.KantiTiny=class extends globalThis.ISDKPluginBase {}
P.Type=class extends globalThis.ISDKObjectTypeBase {}
P.Instance=class extends globalThis.ISDKInstanceBase {
 constructor(){super();this.level=0;this.voice=Kanti.attach(v=>this.level=v)}
 _release(){this.voice.stop();super._release()}
}
P.Acts={Speak(text){this.voice.speak(text).catch(console.error)}}
P.Cnds={}
P.Exps={Loudness(){return this.level}}
"""
files['aces.json']=dump({'voice':{'actions':[{'id':'speak','scriptName':'Speak','params':[{'id':'text','type':'string'}]}],'conditions':[],'expressions':[{'id':'loudness','expressionName':'Loudness','returnType':'number'}]}})
info={'name':'Kanti Tiny','description':'Offline English speech','help-url':'https://kantiai.com','properties':{},'aceCategories':{'voice':'Voice'},'conditions':{},'actions':{'speak':{'list-name':'Speak','display-text':'Speak {0}','description':'Play English dialogue.','params':{'text':{'name':'Text','desc':'English dialogue'}}}},'expressions':{'loudness':{'description':'Current level from zero to one.','translated-name':'Loudness'}}}
files['lang/en-US.json']=dump({'languageTag':'en-US','fileDescription':'Kanti Tiny','text':{'plugins':{'kantitiny':info}}})
files['icon.svg']='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="13" fill="#174c42"/><path d="M19 12v40m1-14L44 15M29 29l18 23" stroke="#cbfb96" stroke-width="8"/></svg>'
for f in ['NOTICE','LICENSE','CMUDICT-LICENSE']: files[f]=Path(f).read_text()
files['addon.json']=dump({'is-c3-addon':True,'sdk-version':2,'supports-worker-mode':False,'min-construct-version':'r401','type':'plugin','name':'Kanti Tiny','id':'KantiTiny','version':'1.0.1.0','author':'Kanti AI','website':'https://kantiai.com','documentation':'https://kantiai.com','description':info['description'],'editor-scripts':['plugin.js'],'file-list':list(files)+['addon.json']})
with zipfile.ZipFile('construct/kanti-tts.c3addon','w',zipfile.ZIP_DEFLATED) as z:
    for k,v in files.items():
        z.writestr(zipfile.ZipInfo(k,(2026,12,29,0,0,0)),v,compress_type=zipfile.ZIP_DEFLATED)
def resource(resource_type,name,**extra):
    return {'$'+resource_type:('v1' if resource_type=='GMExtensionFile' else ''),'%Name':name,'name':name,'resourceType':resource_type,'resourceVersion':'2.0',**extra}
functions=[resource('GMExtensionFunction',n,argCount=0,args=a,documentation='',externalName=n,help=h,hidden=False,kind=5,returnType=t) for n,a,h,t in [('kt_speak',[1],'kt_speak(text)',2),('kt_loudness',[],'kt_loudness()',2),('kt_stop',[],'kt_stop()',2),('kt_last_error',[],'kt_last_error()',1)]]
file=resource('GMExtensionFile','KantiTiny.js',filename='KantiTiny.js',constants=[],copyToTargets=32,final='',functions=functions,init='',kind=5,origname='',ProxyFiles=[],uncompress=False,usesRunnerInterface=False)
gm=resource('GMExtension','KantiTiny',author='Kanti AI',classname='',copyToTargets=32,description='Offline English voice',extensionVersion='1.0.1',files=[file],options=[],parent={'name':'Extensions','path':'folders/Extensions.yy'},productId='',html5Props=True,supportedTargets=32,exportToGame=True,license='Apache-2.0',packageId='',optionsFile='options.json',IncludedResources=[],hasConvertedCodeInjection=True)
Path('gamemaker/KantiTiny.yy').write_text(dump(gm))
