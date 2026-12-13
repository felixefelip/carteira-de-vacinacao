import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tipo", "secao"]

  connect() {
    this.alternar()
  }

  alternar() {
    this.secaoTargets.forEach((secao) => {
      secao.hidden = secao.dataset.tipo !== this.tipoTarget.value
    })
  }
}
