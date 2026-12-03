import { describe, expect, it } from "vitest";
import { bootStimulus } from "support/stimulus";
import FlagController from "controllers/flag_controller";
import { findEl } from "helpers/find_el";

function buildWord(): HTMLButtonElement {
  const word = document.createElement("button");
  word.type = "button";
  word.setAttribute("data-action", "flag#place");
  word.setAttribute("data-flag-lookup-param", "lookup-3");
  word.setAttribute("data-flag-sentence-param", "41");
  word.setAttribute("data-flag-token-param", "2");
  word.textContent = "花";
  return word;
}

function buildInput(name: string): HTMLInputElement {
  const input = document.createElement("input");
  input.type = "hidden";
  input.name = name;
  return input;
}

function buildForm(): HTMLFormElement {
  const form = document.createElement("form");
  form.id = "lookup-3-flag-form";
  const message = document.createElement("p");
  message.className = "flag-form__message";
  message.textContent = "Thanks!";
  form.append(buildInput("sentence_id"), buildInput("token_index"), message);
  return form;
}

async function clickWord(): Promise<HTMLFormElement> {
  const wrapper = document.createElement("div");
  wrapper.setAttribute("data-controller", "flag");
  wrapper.append(buildWord(), buildForm());
  document.body.replaceChildren(wrapper);
  await bootStimulus("flag", FlagController);
  findEl(document, "button").click();
  return findEl(document, "form");
}

function field(form: HTMLFormElement, name: string): string {
  return findEl(form, "input", `[name='${name}']`).value;
}

describe("place", () => {
  it("tells the form which sentence the word is in", async () => {
    const form = await clickWord();

    expect(field(form, "sentence_id")).toBe("41");
  });

  it("tells the form which token the word is", async () => {
    const form = await clickWord();

    expect(field(form, "token_index")).toBe("2");
  });

  it("clears what the form said after its last note", async () => {
    const form = await clickWord();

    expect(findEl(form, "p").textContent).toBe("");
  });
});
