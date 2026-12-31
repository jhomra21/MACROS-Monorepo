import worker from "../../worker/usda-proxy/src/index.ts";

export default {
  fetch(request, env, ctx) {
    const throwingBudget = {
      idFromName: () => "usda",
      get: () => ({
        acquire: async () => { throw new Error("synthetic budget outage"); },
        // Longer than the 500 ms wait, so v2 sees one slow and one throwing limiter.
        acquireFoodSearch: () => new Promise((resolve) => setTimeout(() => resolve({ allowed: true }), 2000)),
      }),
    };

    return worker.fetch(request, { ...env, USDA_BUDGET: throwingBudget }, ctx);
  },
};
