import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["table", "subGroupFilter", "resolutionFilter"]

  filter() {
    const subGroup = this.subGroupFilterTarget.value
    const resolution = this.resolutionFilterTarget.value

    this.tableTarget.querySelectorAll("tbody tr").forEach(row => {
      const matchSub = !subGroup || row.dataset.subGroup === subGroup
      const matchRes = !resolution || row.dataset.resolution === resolution
      row.style.display = (matchSub && matchRes) ? "" : "none"
    })
  }
}
