// osascript -l JavaScript xcode.js XCODE_APP PROJECT build|test
function run([app, path, action]) {
  const xcode = Application(app)
  xcode.launch()
  delay(8)
  xcode.open(Path(path))
  const wait = (what, ready) => { for (let i = 0; i < 480; i++) { try { if (ready()) return } catch (e) {} delay(0.5) } throw new Error('too slow: ' + what) }
  const find = () => xcode.workspaceDocuments().find(d => d.name().startsWith('CoffeeApp'))
  wait('open', () => find().loaded())
  delay(3)
  const doc = find()
  const result = action === 'build' ? doc.build() : doc.test()
  wait(action, () => result.completed())
  return result.status()
}
