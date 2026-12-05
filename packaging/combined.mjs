import { accessSync, constants } from "node:fs";
import { extname, join } from "node:path";
import { bootstrap } from "./dist/bootstrap.js";

const WEB_ROOT = join(import.meta.dirname, "..", "web");
const WEB_INDEX = join(WEB_ROOT, "index.html");
const GET_METHOD = "GET";
const HTML_RESPONSE_TYPE = "html";
const RESERVED_PATH_PATTERN = /^\/(api|health|assets)(\/|$)/;

accessSync(WEB_INDEX, constants.R_OK);

await bootstrap((app) => {
  app.useStaticAssets(WEB_ROOT);
  app.use((request, response, next) => {
    if (
      request.method === GET_METHOD &&
      request.accepts(HTML_RESPONSE_TYPE) &&
      !extname(request.path) &&
      !RESERVED_PATH_PATTERN.test(request.path)
    ) {
      response.sendFile(WEB_INDEX);
      return;
    }
    next();
  });
});
