import { Controller } from "@hotwired/stimulus"

// 관리자 목록의 사용 여부 스위치. 바꾸는 즉시 저장하고, 실패하면 원래대로 돌린다
export default class extends Controller {
  static targets = ["input", "label"]
  static values = { url: String, shown: String, hidden: String, error: String }

  async change() {
    const enable = this.inputTarget.checked

    this.inputTarget.disabled = true
    try {
      const response = await fetch(this.urlValue, {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
        },
        body: JSON.stringify({ enable })
      })
      const data = await response.json().catch(() => ({}))
      if (!response.ok) {
        throw new Error(data.errors?.join(", ") || this.errorValue)
      }
      this.render(data.enable)
    } catch (error) {
      this.render(!enable)
      alert(error.message)
    } finally {
      this.inputTarget.disabled = false
    }
  }

  render(value) {
    this.inputTarget.checked = value
    this.labelTarget.textContent = value ? this.shownValue : this.hiddenValue
  }
}
