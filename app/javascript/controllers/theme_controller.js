import { Controller } from "@hotwired/stimulus"

const STORAGE_KEY = "theme"
const darkMedia = window.matchMedia("(prefers-color-scheme: dark)")

// 밝은/어두운 테마. <html> 에 붙어 data-bs-theme 를 정하고, 고른 테마는 localStorage 에 기억한다.
// 고른 적이 없으면 운영체제 설정을 따른다
//
//   <html data-controller="theme" data-action="turbo:load@document->theme#apply">
//   <button data-action="theme#toggle">
export default class extends Controller {
  connect() {
    this.followSystem = () => { if (!this.stored) this.apply() }
    darkMedia.addEventListener("change", this.followSystem)
    this.apply()
  }

  disconnect() {
    darkMedia.removeEventListener("change", this.followSystem)
  }

  toggle() {
    const next = this.element.getAttribute("data-bs-theme") === "dark" ? "light" : "dark"
    localStorage.setItem(STORAGE_KEY, next)
    this.apply()
  }

  apply() {
    this.element.setAttribute("data-bs-theme", this.stored || (darkMedia.matches ? "dark" : "light"))
  }

  get stored() {
    const theme = localStorage.getItem(STORAGE_KEY)
    return theme === "light" || theme === "dark" ? theme : null
  }
}
