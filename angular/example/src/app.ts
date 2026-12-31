import {Component, signal} from "@angular/core"
import {KantiSay, injectKanti} from "kanti-tts-angular"

@Component({
  selector: "app-root",
  imports: [KantiSay],
  template: `
    <label>Text <input [value]="text()" (input)="text.set($any($event.target).value)"></label>
    @if (shown()) { <kanti-say class="say" [text]="text()" label="Speak" /> }
    <button class="remove" (click)="shown.set(false)">Remove</button>
    <p>
      <svg width="120" height="120" viewBox="0 0 120 120">
        <circle cx="60" cy="60" r="56" fill="#ffd166" />
        <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
        <ellipse cx="60" cy="80" rx="16" [attr.ry]="mouth()" />
      </svg>
      <button (click)="face.toggle('My mouth moves with the sound.')">{{ face.speaking() ? 'Stop' : 'Talk' }}</button>
      <output>{{ face.error()?.message }}</output>
    </p>`
})
export class App {
  text = signal("Hello there.")
  shown = signal(true)
  mouth = signal(2)
  face = injectKanti({onLevel: level => this.mouth.set(2 + 14 * level)})
}
