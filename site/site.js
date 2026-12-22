// Menú plegado en pantallas chicas y botones de copiar.
const menu = document.querySelector(".menu")
if (menu && window.matchMedia("(max-width: 860px)").matches) menu.open = false

async function copy(button, text) {
  const label = button.textContent
  try {
    await navigator.clipboard.writeText(await text())
    button.textContent = "Copiado"
  } catch {
    button.textContent = "No se pudo copiar"
  }
  setTimeout(() => { button.textContent = label }, 1600)
}

document.addEventListener("click", (event) => {
  const button = event.target.closest(".copy, .copy-page")
  if (!button) return
  if (button.matches(".copy")) {
    copy(button, () => button.parentElement.querySelector("code").textContent)
  } else {
    copy(button, async () => {
      const response = await fetch(button.dataset.source)
      if (!response.ok) throw new Error(response.status)
      return response.text()
    })
  }
})
