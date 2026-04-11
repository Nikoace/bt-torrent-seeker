import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["table", "subGroupFilter", "resolutionFilter", "languageFilter", "sourceFilter"]

  filter() {
    const subGroup = this.subGroupFilterTarget.value
    const resolution = this.resolutionFilterTarget.value
    const language = this.hasLanguageFilterTarget ? this.languageFilterTarget.value : ""
    const source = this.hasSourceFilterTarget ? this.sourceFilterTarget.value : ""

    this.tableTarget.querySelectorAll("tbody tr").forEach(row => {
      const matchSub = !subGroup || row.dataset.subGroup === subGroup
      const matchRes = !resolution || row.dataset.resolution === resolution
      const matchLang = !language || row.dataset.language === language
      const matchSrc = !source || row.dataset.source === source
      row.style.display = (matchSub && matchRes && matchLang && matchSrc) ? "" : "none"
    })
  }
}
