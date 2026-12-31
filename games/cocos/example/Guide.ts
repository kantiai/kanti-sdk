import {_decorator, Component, Node} from 'cc'
@_decorator.ccclass('Guide')
export class Guide extends Component {
  private voice: any
  start() {
    this.voice = (globalThis as any).Kanti.forNode(this.node)
    const mouth = this.node.getChildByName('Mouth')!
    this.node.on('loudness',(v:number)=>mouth.setScale(1,0.1+v,1))
    this.node.on(Node.EventType.TOUCH_END,()=>this.voice.speak('The ferry leaves at six.'))
  }
  onDestroy() { this.voice.stop() }
}
