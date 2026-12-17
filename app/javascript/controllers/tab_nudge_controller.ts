import { Controller } from "@hotwired/stimulus";

const NUDGE = "study-tabs__tab--nudge";

interface Place {
  page: number;
  unseen: boolean;
}

function placeOf(targets: HTMLElement[]): Place | null {
  const [target] = targets;
  if (!target) {
    return null;
  }

  const { page, unseen } = target.dataset;
  return { page: Number(page), unseen: unseen !== undefined };
}

/*
 * Nudges the learner to the Read tab while study has reached past the page
 * they're reading, and to the Study tab while they read past it, or read it
 * while it still has words they haven't seen. Each frame carries its page,
 * so the nudge follows every new card and turned page.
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
    const study = placeOf(this.studyPageTargets);
    const read = placeOf(this.readPageTargets);
    const ready = study !== null && read !== null;
    const behind = ready && study.page > read.page;
    const ahead = ready && read.page > study.page;
    const level = ready && read.page === study.page && study.unseen;

    this.readTabTarget.classList.toggle(NUDGE, behind);
    this.studyTabTarget.classList.toggle(NUDGE, ahead || level);
  }
}
