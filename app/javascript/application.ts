// Entry point for the build script in your package.json
import "@hotwired/turbo-rails";
import "@rails/activestorage";
import { registerServiceWorker } from "./pwa/register";
import { session } from "@hotwired/turbo";
import { syncPushSubscription } from "./pwa/push_sync";

import "./controllers/index";

session.drive = false;

registerServiceWorker();
void syncPushSubscription();
