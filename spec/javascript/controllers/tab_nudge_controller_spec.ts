import { describe, expect, it } from "vitest";
import { bootStimulus } from "support/stimulus";
import { ensure } from "helpers/ensure";
import TabNudgeController from "controllers/tab_nudge_controller";

const NUDGE = "study-tabs__tab--nudge";

function buildTab(name: string): HTMLLabelElement {
  const tab = document.createElement("label");
  tab.setAttribute("data-tab-nudge-target", `${name}Tab`);
  return tab;
}

function buildPage(name: string, page: number): HTMLElement {
  const element = document.createElement("div");
  element.setAttribute("data-tab-nudge-target", `${name}Page`);
  element.setAttribute("data-page", String(page));
  return element;
}

function buildUnseen(page: number): HTMLElement {
  const element = buildPage("study", page);
  element.setAttribute("data-unseen", "");
  return element;
}

async function bootPage(...pages: HTMLElement[]): Promise<HTMLElement> {
  const page = document.createElement("div");
  page.setAttribute("data-controller", "tab-nudge");
  page.append(buildTab("study"), buildTab("read"), ...pages);
  document.body.replaceChildren(page);
  await bootStimulus("tab-nudge", TabNudgeController);
  return page;
}

function nudged(page: HTMLElement): string[] {
  const tabs = [...page.querySelectorAll(`.${NUDGE}`)];
  return tabs.map((tab) => {
    return ensure(tab.getAttribute("data-tab-nudge-target"));
  });
}

async function settle(): Promise<void> {
  await Promise.resolve();
}

describe("on load", () => {
  it("nudges to Read when study has passed the page read", async () => {
    const page = await bootPage(buildPage("study", 7), buildPage("read", 4));

    expect(nudged(page)).toStrictEqual(["readTab"]);
  });

  it("nudges to Study when reading has passed the page studied", async () => {
    const page = await bootPage(buildPage("study", 2), buildPage("read", 4));

    expect(nudged(page)).toStrictEqual(["studyTab"]);
  });

  it("nudges to neither on the same page once every word is seen", async () => {
    const page = await bootPage(buildPage("study", 4), buildPage("read", 4));

    expect(nudged(page)).toStrictEqual([]);
  });

  it("nudges to Study on the same page with words unseen", async () => {
    const page = await bootPage(buildUnseen(4), buildPage("read", 4));

    expect(nudged(page)).toStrictEqual(["studyTab"]);
  });

  it("nudges to Read when study has passed with words unseen", async () => {
    const page = await bootPage(buildUnseen(7), buildPage("read", 4));

    expect(nudged(page)).toStrictEqual(["readTab"]);
  });

  it("nudges to neither with no card to study", async () => {
    const page = await bootPage(buildPage("read", 4));

    expect(nudged(page)).toStrictEqual([]);
  });
});

describe("as the frames change", () => {
  it("follows a turned page", async () => {
    const page = await bootPage(buildPage("study", 7), buildPage("read", 4));
    page.querySelector("[data-page='4']")?.remove();
    page.append(buildPage("read", 9));
    await settle();

    expect(nudged(page)).toStrictEqual(["studyTab"]);
  });

  it("stops once no card is left to study", async () => {
    const page = await bootPage(buildPage("study", 7), buildPage("read", 4));
    page.querySelector("[data-page='7']")?.remove();
    await settle();

    expect(nudged(page)).toStrictEqual([]);
  });
});
