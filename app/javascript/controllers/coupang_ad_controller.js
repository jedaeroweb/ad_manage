import { Controller } from "@hotwired/stimulus"

const SCRIPT_URL = "https://ads-partners.coupang.com/g.js"
let loading

// g.js 는 한 번만 불러온다
function loadScript() {
  loading ||= new Promise((resolve, reject) => {
    const script = document.createElement("script")
    script.src = SCRIPT_URL
    script.onload = resolve
    script.onerror = () => {
      loading = null
      reject(new Error("g.js 를 불러오지 못했습니다"))
    }
    document.head.append(script)
  })
  return loading
}

// 화면이 열릴 때마다 광고 칸을 비우고 쿠팡 배너를 새로 넣는다.
// Turbo 가 저장해 둔 화면(뒤로 가기)에는 이미 채워진 광고가 남아 있어 비우지 않으면 두 개가 된다
//
//   <div data-controller="coupang-ad" data-coupang-ad-options-value="{...}"></div>
export default class extends Controller {
  static values = { options: Object }

  async connect() {
    if (document.documentElement.hasAttribute("data-turbo-preview")) return

    try {
      await loadScript()
      if (!this.element.isConnected) return

      this.element.replaceChildren()
      // container 를 주지 않으면 문서의 마지막 script 앞에 광고가 들어간다
      new window.PartnersCoupang.G({ ...this.optionsValue, container: this.element })
    } catch (error) {
      console.warn("Coupang:", error.message)
    }
  }
}
