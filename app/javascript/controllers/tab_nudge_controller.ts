import { Controller } from "@hotwired/stimulus";

const NUDGE = "study-tabs__tab--nudge";

function pageOf(targets: HTMLElement[]): number | null {
  const [target] = targets;
  if (!target) {
    return null;
  }

  return Number(target.dataset.page);
}

/*
 * Nudges the learner to the Read tab while study has reached past the page
 * they're reading, and to the Study tab while they read past it. Each frame
 * carries its page, so the nudge follows every new card and turned page.
 */
export default class extends Controller {
  static override targets = ["studyPage", "readPage", "studyTab", "readTab"];

  declare readonly studyPageTargets: HTMLElement[];

  declare readonly readPageTargets: HTMLElement[];

  declare readonly studyTabTarget: HTMLElement;

  declare readonly readTabTarget: HTMLElement;

  studyPageTargetConnected(): void {
    this.update();
  }

  studyPageTargetDisconnected(): void {
    this.update();
  }

  readPageTargetConnected(): void {
    this.update();
  }

  // With no card showing there is nothing to study, so neither tab glows.
  update(): void {
    const study = pageOf(this.studyPageTargets);
    const read = pageOf(this.readPageTargets);
    const ready = study !== null && read !== null;

    this.readTabTarget.classList.toggle(NUDGE, ready && study > read);
    this.studyTabTarget.classList.toggle(NUDGE, ready && read > study);
  }
}
