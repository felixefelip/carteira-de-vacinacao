import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { intervalo: { type: Number, default: 3000 } }

  connect() {
    this.temporizador = setTimeout(() => Turbo.visit(window.location.href, { action: "replace" }), this.intervaloValue)
  }

  disconnect() {
    clearTimeout(this.temporizador)
  }
}
