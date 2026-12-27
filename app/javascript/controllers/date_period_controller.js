import { Controller } from "@hotwired/stimulus"

// 검색 폼의 기간 버튼(오늘, 1주일, 1개월…)을 고르면 시작일·종료일을 채운다.
// 버튼 값은 오늘부터 며칠 전부터인지이고, "all"/"false" 는 기간 조건을 비운다
//
//   <form data-controller="date-period">
//     <button type="button" value="7" data-action="date-period#select">
//     <input type="date" data-date-period-target="start"> <input type="date" data-date-period-target="end">
export default class extends Controller {
  static targets = ["start", "end"]

  select(event) {
    const days = event.currentTarget.value
    if (days === "all" || days === "false") {
      this.fill("", "")
      return
    }

    const end = new Date()
    const start = new Date()
    start.setDate(end.getDate() - Number(days))
    this.fill(this.format(start), this.format(end))
  }

  fill(start, end) {
    this.startTarget.value = start
    this.endTarget.value = end
  }

  // 브라우저 시간대 기준 YYYY-MM-DD
  format(date) {
    const pad = value => String(value).padStart(2, "0")
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
  }
}
