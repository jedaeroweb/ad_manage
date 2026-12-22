import { Controller } from "@hotwired/stimulus"

const SPIN_MS = 4500
const wait = ms => new Promise(resolve => setTimeout(resolve, ms))
// 문구는 화면의 언어에 맞춰 texts 값으로 받는다
const fill = (text, name, value) => text.split(`%{${name}}`).join(value)
const pointText = value => `${Number(value).toLocaleString("ko-KR")}P`

// 룰렛. 결과는 서버가 정하고, 여기서는 서버가 알려 준 칸에 멈추도록 돌리기만 한다
export default class extends Controller {
  static targets = ["wheel", "spin", "result", "present", "history", "empty"]
  static values = { url: String, cost: Number, texts: Object }

  connect() {
    this.rotation = 0
  }

  async spin() {
    const texts = this.textsValue
    const button = this.spinTarget

    button.disabled = true
    this.presentTarget.hidden = true
    this.resultTarget.classList.remove("win")
    this.resultTarget.textContent = texts.spinning

    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        headers: { "Accept": "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content }
      })
      const data = await response.json().catch(() => ({}))
      if (!response.ok) {
        throw new Error(data.error || texts.failed)
      }

      this.showBalance(data.balance - data.amount)
      await this.spinTo(data.index)

      this.showBalance(data.balance)
      this.resultTarget.textContent = data.win ? fill(texts.win, "title", data.title) : texts.lose
      if (data.win && data.amount > 0 && !data.title.includes(data.amount)) {
        this.resultTarget.textContent += ` ${fill(texts.bonus, "point", pointText(data.amount))}`
      }
      this.resultTarget.classList.toggle("win", data.win)
      if (data.present) {
        this.presentTarget.src = data.present.photo
        this.presentTarget.alt = data.present.title
        this.presentTarget.hidden = false
      }
      this.addHistory(data.title, texts.now)
      button.disabled = data.balance < this.costValue
    } catch (error) {
      this.resultTarget.textContent = error.message
      button.disabled = false
    }
  }

  async spinTo(index) {
    const wheel = this.wheelTarget
    const angle = 360 / Number(wheel.dataset.slots)
    // 칸 가운데에서 조금 벗어나게 멈춘다. 경계에는 걸리지 않는다
    const target = 360 - (index + 0.5) * angle + (Math.random() - 0.5) * angle * 0.6
    const quick = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    const duration = quick ? 0 : SPIN_MS

    this.rotation += (quick ? 0 : 5 * 360) + ((target - this.rotation) % 360 + 360) % 360
    wheel.style.transition = `transform ${duration}ms cubic-bezier(.12,.75,.15,1)`
    wheel.style.transform = `rotate(${this.rotation}deg)`
    await wait(duration + 50)
  }

  // 머리말의 포인트 칩처럼 룰렛 밖에 있는 잔액도 함께 바꾼다
  showBalance(value) {
    document.querySelectorAll("[data-point-balance]").forEach(element => { element.textContent = pointText(value) })
  }

  addHistory(title, now) {
    if (!this.hasHistoryTarget) return

    const item = document.createElement("li")
    const name = document.createElement("span")
    const time = document.createElement("time")
    name.textContent = title
    time.textContent = now
    item.append(name, time)
    this.historyTarget.prepend(item)
    while (this.historyTarget.children.length > 10) this.historyTarget.lastElementChild.remove()
    if (this.hasEmptyTarget) this.emptyTarget.hidden = true
  }
}
