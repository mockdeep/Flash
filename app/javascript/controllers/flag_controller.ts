import { Controller } from "@hotwired/stimulus";
import { findEl } from "helpers/find_el";

interface PlaceEvent {
  params: { lookup: string; sentence: number; token: number };
}

/*
 * A Read-tab popover is shared by every place that writes its word the
 * same way, so clicking a word tells the popover's flag form which one it
 * is, and clears what the form said after its last note.
 */
export default class extends Controller {
  place(event: PlaceEvent): void {
    const { lookup, sentence, token } = event.params;
    const form = findEl(this.element, "form", `#${lookup}-flag-form`);

    findEl(form, "input", "[name='sentence_id']").value = String(sentence);
    findEl(form, "input", "[name='token_index']").value = String(token);
    findEl(form, "p", ".flag-form__message").textContent = "";
  }
}
