import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["selectAll", "row", "copyBtn", "selectedCount"]

  toggleAll(event) {
    const checked = event.target.checked
    this.rowTargets.forEach(checkbox => { checkbox.checked = checked })
    this.updateCount()
  }

  updateCount() {
    const selected = this.rowTargets.filter(cb => cb.checked)
    if (selected.length > 0) {
      this.selectedCountTarget.textContent = `已选 ${selected.length} 条`
      this.selectedCountTarget.classList.remove("hidden")
      this.copyBtnTarget.textContent = `复制已选 (${selected.length} 条)`
    } else {
      this.selectedCountTarget.classList.add("hidden")
      this.copyBtnTarget.textContent = "复制全部磁力链"
    }
  }

  copyVisible() {
    const selectedRows = this.rowTargets.filter(cb => cb.checked)
    let magnets

    if (selectedRows.length > 0) {
      magnets = selectedRows.map(cb => cb.closest("tr").dataset.magnet)
    } else {
      magnets = Array.from(
        this.element.querySelectorAll("tbody tr:not([style*='display: none'])")
      ).map(row => row.dataset.magnet)
    }

    magnets = magnets.filter(Boolean)
    if (magnets.length === 0) return

    navigator.clipboard.writeText(magnets.join("\n")).then(() => {
      const btn = this.copyBtnTarget
      const original = btn.textContent
      btn.textContent = `已复制 ✓ (${magnets.length} 条)`
      btn.disabled = true
      setTimeout(() => {
        btn.textContent = original
        btn.disabled = false
      }, 2000)
    })
  }
}
