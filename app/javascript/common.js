
(() => {
    'use strict'

    const getStoredTheme = () => localStorage.getItem('theme')
    const setStoredTheme = theme => localStorage.setItem('theme', theme)

    const getPreferredTheme = () => {
        const storedTheme = getStoredTheme()
        if (storedTheme) {
            return storedTheme
        }

        return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'
    }

    const setTheme = theme => {
        if(theme === 'auto') {
            if (window.matchMedia('(prefers-color-scheme: dark)').matches) {
                document.documentElement.setAttribute('data-bs-theme', 'dark');
            } else {
                document.documentElement.setAttribute('data-bs-theme', 'light');
            }
        } else {
            document.documentElement.setAttribute('data-bs-theme',theme);
        }
    }

    setTheme(getPreferredTheme())

    const showActiveTheme = (theme, focus = false) => {
        const themeSwitcher = document.querySelector('#bd-theme')

        if (!themeSwitcher) {
            return
        }

        const themeSwitcherText = document.querySelector('#bd-theme-text')
        const activeThemeIcon = document.querySelector('.theme-icon-active use')
        const btnToActive = document.querySelector(`[data-bs-theme-value="${theme}"]`)
        const svgOfActiveBtn = btnToActive.querySelector('svg use').getAttribute('href')

        document.querySelectorAll('[data-bs-theme-value]').forEach(element => {
            element.classList.remove('active')
            element.setAttribute('aria-pressed', 'false')
        })

        btnToActive.classList.add('active')
        btnToActive.setAttribute('aria-pressed', 'true')
        activeThemeIcon.setAttribute('href', svgOfActiveBtn)
        const themeSwitcherLabel = `${themeSwitcherText.textContent} (${btnToActive.dataset.bsThemeValue})`
        themeSwitcher.setAttribute('aria-label', themeSwitcherLabel)

        if (focus) {
            themeSwitcher.focus()
        }
    }

    window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
        const storedTheme = getStoredTheme()
        if (storedTheme !== 'light' && storedTheme !== 'dark') {
            setTheme(getPreferredTheme())
        }
    })

    window.addEventListener('DOMContentLoaded', () => {
        showActiveTheme(getPreferredTheme())

        document.querySelectorAll('[data-bs-theme-value]')
            .forEach(toggle => {
                toggle.addEventListener('click', () => {
                    const theme = toggle.getAttribute('data-bs-theme-value')
                    setStoredTheme(theme)
                    setTheme(theme)
                    showActiveTheme(theme, true)
                })
            })
    })

    // 관리자 푸터의 테마 버튼. Turbo 이동 때 중복되지 않게 document 한 곳에서만 처리한다
    document.addEventListener('click', event => {
        if (!event.target.closest('[data-theme-toggle]')) {
            return
        }

        const next = document.documentElement.getAttribute('data-bs-theme') === 'dark' ? 'light' : 'dark'
        setStoredTheme(next)
        setTheme(next)
    })
    document.addEventListener('turbo:load', () => setTheme(getPreferredTheme()))

    // 관리자 목록의 사용 여부 스위치. 바꾸는 즉시 저장하고, 실패하면 원래대로 돌린다
    document.addEventListener('change', async event => {
        const input = event.target.closest('[data-enable-toggle]')
        if (!input) {
            return
        }

        const enable = input.checked
        const label = document.querySelector(`label[for="${input.id}"]`)
        const render = value => {
            input.checked = value
            label.textContent = value ? input.dataset.shown : input.dataset.hidden
        }

        input.disabled = true
        try {
            const response = await fetch(input.dataset.enableToggle, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-Token': document.querySelector('meta[name="csrf-token"]')?.content
                },
                body: JSON.stringify({ enable })
            })
            const data = await response.json().catch(() => ({}))
            if (!response.ok) {
                throw new Error(data.errors?.join(', ') || input.dataset.error)
            }
            render(data.enable)
        } catch (error) {
            render(!enable)
            alert(error.message)
        } finally {
            input.disabled = false
        }
    })
})()
