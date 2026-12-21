// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "rails-ujs"

import "jquery";
import "jquery-ui";
import "jquery-pagination";

import * as bootstrap from 'bootstrap';
window.Modal = bootstrap.Modal;

// 열린 모바일 메뉴가 뒤로 가기 화면에 남지 않게 저장 전에 닫아 둔다
document.addEventListener('turbo:before-cache', () => {
  const menu = document.getElementById('mobile-menu')
  if (!menu) return
  window.bootstrap.Offcanvas.getInstance(menu)?.dispose() // UMD 파일이라 import 한 이름은 비어 있다
  menu.classList.remove('show', 'showing', 'hiding')
  document.querySelectorAll('.offcanvas-backdrop').forEach(element => element.remove())
  document.body.removeAttribute('style')
})

import 'common'
import 'index'
import 'roulette'
