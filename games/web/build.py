from pathlib import Path
from bundle import bundle
import base64,json,re,zipfile
base=bundle()+Path('web/player.js').read_text()
MARK='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="13" fill="#174c42"/><path d="M19 12v40m1-14L44 15M29 29l18 23" stroke="#cbfb96" stroke-width="8"/></svg>'
ICON='data:image/svg+xml;base64,'+base64.b64encode(MARK.encode()).decode()
def dump(o): return json.dumps(o,indent=2,ensure_ascii=False)
for name in ['phaser','playcanvas','cocos','rpgmaker','gamemaker']:
    folder=Path(name)
    s=(folder/'header.js').read_text() if name=='rpgmaker' else ''
    code=base+'\n'+(folder/'entry.js').read_text()
    if name=='rpgmaker': code=re.sub(r'([\w.]+) \?\?= ',r'\1 = \1 ?? ',code)  # RPG Maker MZ 1.0 has Chromium 84
    (folder/'KantiTiny.js').write_text(s+code)
def js(code):
    return {'type':'BuiltinCommonInstructions::JsCode','inlineCode':code,'parameterObjects':'','useStrict':True,'eventsSheetExpanded':False}
def argument(name,kind,description,long='',default='',optional=False):
    return dict(codeOnly=False,defaultValue=default,description=description,longDescription=long,name=name,optional=optional,supplementaryInformation='',type=kind)
def function(kind,name,title,description,code,sentence='',params=[],**extra):
    return dict(description=description,fullName=title,functionType=kind,group='',name=name,private=False,sentence=sentence,events=[js(code)],parameters=params,objectGroups=[],**extra)
number={'expressionType':{'type':'expression'}}
string={'expressionType':{'type':'string'}}
state='const kanti = gdjs.__kantiTiny;\n'
load=base+"""
gdjs.__kantiTiny = {level: 0, error: '', speaking: false, turn: 0};
gdjs.__kantiTiny.voice = globalThis.Kanti.attach(level => { gdjs.__kantiTiny.level = level; });"""
speak=state+"""const turn = ++kanti.turn;
const reading = eventsFunctionContext.getArgument('Reading');
kanti.error = '';
kanti.speaking = true;
kanti.voice.speak(eventsFunctionContext.getArgument('Text'), reading > 0 ? Math.floor(reading) : undefined)
  .catch(error => { if (turn === kanti.turn) kanti.error = error.message; })
  .then(() => { if (turn === kanti.turn) kanti.speaking = false; });"""
stop=state+'kanti.turn++;\nkanti.speaking = false;\nkanti.voice.stop();'
gd=dict(author='Kanti AI',category='Audio',extensionNamespace='',gdevelopVersion='>=5.5.222',fullName='Kanti Tiny: talking characters',helpPath='https://github.com/kantiai/kanti-tts-gdevelop',
    iconUrl=ICON,previewIconUrl=ICON,name='KantiTiny',shortDescription='Your characters speak any English line you type, offline. With a loudness value for the mouth.',version='1.0.1',
    description=[
        'Text goes in, a voice comes out. The voice is made on the player\'s device, so there is no API key, no server and nothing to record.','',
        'How to use it:','',
        '- Use the action "Speak" with a line of English text. A new line replaces the old one.',
        '- Each frame, set the height of a mouth sprite from the expression `KantiTiny::Loudness()`. It runs from 0 to 1.',
        '- The condition "Is speaking" is true until the line has ended, so a dialogue can go on by itself.',
        '- The action "Stop speaking" stops the line at once.','',
        'In a browser, start the first line from a click, a touch or a key.','',
        'Hear the voice: https://kantiai.com/?utm_source=gdevelop'],
    tags=['speech','voice','tts','text-to-speech','dialogue','npc','lip-sync','audio','accessibility'],authorIds=[],dependencies=[],globalVariables=[],sceneVariables=[],
    eventsFunctions=[
        function('Action','onFirstSceneLoaded','','',load),
        function('Action','Speak','Speak','Say a line of English text. It replaces the line that is playing.',speak,'Speak _PARAM1_',[
            argument('Text','string','What to say'),
            argument('Reading','expression','Reading','Each number from 1 up says the line a little differently. 0 is the usual reading.','0',True)]),
        function('Action','StopSpeaking','Stop speaking','Stop the line that is playing.',stop,'Stop speaking'),
        function('Action','SetVolume','Volume','Change the volume of the voice, also while it speaks.',state+"kanti.voice.volume = eventsFunctionContext.getArgument('Volume') / 100;",'Set the volume of the voice to _PARAM1_',[
            argument('Volume','expression','Volume from 0 to 100','','100')]),
        function('Condition','IsSpeaking','Is speaking','Check if a line is being prepared or played.',state+'eventsFunctionContext.returnValue = !!kanti && kanti.speaking;','Kanti Tiny is speaking'),
        function('Expression','Loudness','Loudness','How loud the voice is right now, from 0 to 1. Use it for a mouth.',state+'eventsFunctionContext.returnValue = kanti ? kanti.level : 0;',**number),
        function('StringExpression','LastError','Last error','Why the last line was not spoken. Empty if all is well.',state+"eventsFunctionContext.returnValue = kanti ? kanti.error : '';",**string)],
    eventsBasedBehaviors=[],eventsBasedObjects=[])
Path('gdevelop/KantiTiny.json').write_text(dump(gd)+'\n')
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
    this._info.SetC3RuntimeScripts(['c3runtime/main.js'])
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
 constructor(){super();this.level=0;this.speaking=false;this.error='';this.turn=0;this.voice=Kanti.attach(v=>this.level=v)}
 _release(){this.halt();super._release()}
 halt(){this.turn++;this.speaking=false;this.voice.stop()}
 async say(text,reading){
  const turn=++this.turn
  this.speaking=true
  this.error=''
  try{await this.voice.speak(text,reading>0?Math.floor(reading):undefined)}
  catch(error){if(turn===this.turn)this.error=error.message}
  if(turn!==this.turn)return
  this.speaking=false
  this._trigger(this.error?P.Cnds.OnError:P.Cnds.OnEnd)
 }
}
P.Acts={Speak(text,reading){this.say(text,reading)},Stop(){this.halt()},SetVolume(volume){this.voice.volume=volume/100}}
P.Cnds={IsSpeaking(){return this.speaking},OnEnd(){return true},OnError(){return true}}
P.Exps={Loudness(){return this.level},LastError(){return this.error}}
"""
files['aces.json']=dump({'voice':{
 'actions':[{'id':'speak','scriptName':'Speak','highlight':True,'params':[{'id':'text','type':'string'},{'id':'reading','type':'number','initialValue':'0'}]},{'id':'stop','scriptName':'Stop'},{'id':'set-volume','scriptName':'SetVolume','params':[{'id':'volume','type':'number','initialValue':'100'}]}],
 'conditions':[{'id':'on-end','scriptName':'OnEnd','isTrigger':True,'highlight':True},{'id':'on-error','scriptName':'OnError','isTrigger':True},{'id':'is-speaking','scriptName':'IsSpeaking'}],
 'expressions':[{'id':'loudness','expressionName':'Loudness','returnType':'number','highlight':True},{'id':'last-error','expressionName':'LastError','returnType':'string'}]}})
info={'name':'Kanti Tiny','description':'Your characters speak any English line you type, offline.','help-url':'https://github.com/kantiai/kanti-tts-construct','properties':{},'aceCategories':{'voice':'Voice'},
 'conditions':{'on-end':{'list-name':'On line end','display-text':'On line end','description':'Triggered when a line has been spoken to its end.'},
  'on-error':{'list-name':'On error','display-text':'On error','description':'Triggered when a line could not be spoken. The reason is in the LastError expression.'},
  'is-speaking':{'list-name':'Is speaking','display-text':'Is speaking','description':'True while a line is being prepared or played.'}},
 'actions':{'speak':{'list-name':'Speak','display-text':'Speak {0} (reading {1})','description':'Say a line of English text. It replaces the line that is playing.','params':{'text':{'name':'Text','desc':'What to say, in English.'},'reading':{'name':'Reading','desc':'0 is the usual reading. Each number from 1 up says the line a little differently.'}}},
  'stop':{'list-name':'Stop','display-text':'Stop speaking','description':'Stop the line that is playing.'},
  'set-volume':{'list-name':'Set volume','display-text':'Set volume to {0}','description':'Change the volume of the voice, also while it speaks.','params':{'volume':{'name':'Volume','desc':'From 0 to 100.'}}}},
 'expressions':{'loudness':{'description':'How loud the voice is right now, from 0 to 1. Use it for a mouth.','translated-name':'Loudness'},'last-error':{'description':'Why the last line was not spoken, or empty.','translated-name':'LastError'}}}
files['lang/en-US.json']=dump({'languageTag':'en-US','fileDescription':'Kanti Tiny','text':{'plugins':{'kantitiny':info}}})
files['icon.svg']=MARK
for f in ['NOTICE','LICENSE','CMUDICT-LICENSE']: files[f]=Path(f).read_text()
files['addon.json']=dump({'is-c3-addon':True,'sdk-version':2,'supports-worker-mode':False,'min-construct-version':'r401','type':'plugin','name':'Kanti Tiny','id':'KantiTiny','version':'1.0.1.0','author':'Kanti AI','website':'https://kantiai.com/?utm_source=construct&utm_medium=addon','documentation':'https://github.com/kantiai/kanti-tts-construct','description':info['description'],'editor-scripts':['plugin.js'],'file-list':list(files)+['addon.json']})
with zipfile.ZipFile('construct/kanti-tts.c3addon','w',zipfile.ZIP_DEFLATED) as z:
    for k,v in files.items():
        z.writestr(zipfile.ZipInfo(k,(2026,12,31,0,0,0)),v,compress_type=zipfile.ZIP_DEFLATED)
def resource(resource_type,name,**extra):
    return {'$'+resource_type:('v1' if resource_type=='GMExtensionFile' else ''),'%Name':name,'name':name,'resourceType':resource_type,'resourceVersion':'2.0',**extra}
functions=[resource('GMExtensionFunction',n,argCount=0,args=a,documentation='',externalName=n,help=h,hidden=False,kind=5,returnType=t) for n,a,h,t in [('kt_speak',[1],'kt_speak(text)',2),('kt_loudness',[],'kt_loudness()',2),('kt_stop',[],'kt_stop()',2),('kt_speaking',[],'kt_speaking()',2),('kt_volume',[2],'kt_volume(volume)',2),('kt_last_error',[],'kt_last_error()',1)]]
file=resource('GMExtensionFile','KantiTiny.js',filename='KantiTiny.js',constants=[],copyToTargets=32,final='',functions=functions,init='',kind=5,origname='',ProxyFiles=[],uncompress=False,usesRunnerInterface=False)
gm=resource('GMExtension','KantiTiny',author='Kanti AI',classname='',copyToTargets=32,description='Offline English voice',extensionVersion='1.0.1',files=[file],options=[],parent={'name':'Extensions','path':'folders/Extensions.yy'},productId='',html5Props=True,supportedTargets=32,exportToGame=True,license='Apache-2.0',packageId='',optionsFile='options.json',IncludedResources=[],hasConvertedCodeInjection=True)
Path('gamemaker/KantiTiny.yy').write_text(dump(gm))
