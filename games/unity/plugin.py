from pathlib import Path
import json, sys, hashlib
sys.path.insert(0,'web')
from bundle import bundle
plugins = Path('unity/Assets/KantiTiny/Runtime/Plugins')
(plugins/'WebGL').mkdir(exist_ok=True)
# Worker lives in the WebGL loader. Polling copies a single signed block into the IL2CPP heap.
(plugins/'WebGL/Kanti.jslib').write_text('''mergeInto(LibraryManager.library, {
 KantiStart: function(ptr, seed) {
    if (!Module['KantiJobs']) {
      Module['KantiJobs'] = {next:0};
      ''' + bundle() + '''
    }
    var jobs=Module['KantiJobs'], id=++jobs.next, q=jobs[id]=[];
    globalThis['Kanti'].stream(UTF8ToString(ptr), function(a){q.push(a)}, seed>>>0)
      .then(function(){q.push(-1)},function(error){console.error(error);q.push(-2)});
    return id;
 },
 KantiRead: function(id, ptr) {
    var q=Module['KantiJobs'][id];
    if(!q.length) return 0;
    var a=q.shift();
    if(typeof a==='number') return a;
    HEAP16.set(a,ptr>>1);
    return a.length;
 },
 KantiClose: function(id) {delete Module['KantiJobs'][id]}
});''')
for path, platform, cpu, editor in [
    ('kanti.bundle','OSXUniversal','AnyCPU','OSX'),
    ('x86_64/libkanti.so','Linux64','x86_64','Linux'),
    ('x86_64/kanti.dll','Win64','x86_64','Windows'),
    ('Android/arm64-v8a/libkanti.so','Android','ARM64',None),
    ('Android/armeabi-v7a/libkanti.so','Android','ARMv7',None),
    ('WebGL/Kanti.jslib','WebGL','AnyCPU',None)]:
    key = platform if platform in ('WebGL','Android') else 'Standalone'
    guid=hashlib.sha256(('KantiTiny/'+path).encode()).hexdigest()[:32]
    (plugins/(path+'.meta')).write_text(f'''fileFormatVersion: 2
guid: {guid}
PluginImporter:
  externalObjects: {{}}
  serializedVersion: 2
  iconMap: {{}}
  executionOrder: {{}}
  defineConstraints: []
  isPreloaded: 0
  isOverridable: 0
  isExplicitlyReferenced: 0
  validateReferences: 1
  platformData:
  - first:
      Any:
    second:
      enabled: 0
      settings: {{}}
  - first:
      Editor: Editor
    second:
      enabled: {int(bool(editor))}
      settings:
        CPU: {cpu}
        DefaultValueInitialized: true
        OS: {editor or 'AnyOS'}
  - first:
      {key}: {platform}
    second:
      enabled: 1
      settings:
        CPU: {cpu}
  userData:
  assetBundleName:
  assetBundleVariant:
''')
