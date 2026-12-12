<script setup>
import { computed, onMounted, onUnmounted, ref } from "vue";
import { landingCodeHtml } from "./landingCode";

const current = ref(0);
const playing = ref(true);
const run = ref(1);
let timer;

const steps = [
  {
    lane: "call",
    label: "Client created",
    title: "1 · mongodb.zig accepts the client",
    detail: "create(allocator, options) copies the config strings and allocates buffers. No socket yet.",
    flags: "no socket yet",
    trace: "create → mongodb",
  },
  {
    lane: "call",
    label: "Command enters",
    title: "2 · The facade takes the command",
    detail: "query passes the full command JSON to runCommand and clears the last error.",
    flags: "working",
    trace: "query → wire",
  },
  {
    lane: "call",
    label: "Lazy connect",
    title: "3 · The connection opens on first use",
    detail: "TCP connect, OP_MSG hello and SCRAM-SHA-256 auth happen here. TLS wraps the socket if enabled.",
    flags: "connected",
    trace: "connect → auth",
  },
  {
    lane: "call",
    label: "Command runs",
    title: "4 · BSON goes over the wire",
    detail: "The JSON command is encoded to BSON and sent as OP_MSG (opcode 2013). A mutex serialises the exchange.",
    flags: "sent ✓",
    trace: "OP_MSG → server",
  },
  {
    lane: "result",
    label: "Reply decoded",
    title: "5 · The reply comes back as BSON",
    detail: "The OP_MSG body is unwrapped and decoded into JSON with the caller's allocator.",
    flags: "recorded ✓",
    trace: "server → BSON",
  },
  {
    lane: "result",
    label: "JSON returned",
    title: "6 · Caller-owned JSON is returned",
    detail: "runCommand hands back a JSON slice. The caller frees it.",
    flags: "caller frees",
    trace: "BSON → JSON",
  },
  {
    lane: "result",
    label: "Failure classified",
    title: "7 · A failure is classified",
    detail: "On error, the facade records an ErrorKind in lastError. The Zig error still comes back.",
    flags: "lastError ✓",
    trace: "error → class",
  },
  {
    lane: "result",
    label: "Result delivered",
    title: "8 · mongodb.zig hands back the result",
    detail: "The caller prints the reply or handles the error, then calls deinit.",
    flags: "done ✓",
    trace: "mongodb → caller",
  },
];

const trace = computed(() => steps.slice(0, current.value + 1).map((s) => s.trace));
const active = computed(() => steps[current.value]);

function select(index) {
  current.value = index;
  playing.value = false;
  clearInterval(timer);
}

function advance() {
  if (current.value < steps.length - 1) {
    current.value += 1;
  } else {
    current.value = 0;
    run.value += 1;
  }
}

onMounted(() => {
  timer = setInterval(advance, 1400);
});

onUnmounted(() => clearInterval(timer));
</script>

<template>
  <div class="fs-home">
    <section class="hero container">
      <div class="hero-grid">
        <div class="hero-copy">
          <div class="eyebrow">A native MongoDB driver for Zig.</div>
          <h1>mongodb.zig<br /><span class="hl">A native MongoDB driver for Zig.</span></h1>
          <p class="lead">
            OP_MSG wire protocol, SCRAM-SHA-256 auth and optional OpenSSL TLS. Bring
            your own <code>std.Io</code>.
          </p>
          <div class="cta">
            <a class="btn btn-accent" href="/start">Get started <span>→</span></a>
            <a class="btn" href="/guide">Read the guide</a>
          </div>
          <div class="band">
            <span class="band-tag">VERIFIED</span>
            <span><code>zig build test</code> · Debug + ReleaseSafe</span>
          </div>
        </div>

        <div class="hero-term">
          <div class="note">one logical command</div>
          <div class="term">
            <div class="term-bar">
              <span class="dot r"></span><span class="dot y"></span><span class="dot g"></span>
              <span class="term-title">command trace · run {{ run }}</span>
              <span class="term-status" :class="{ live: playing, paused: !playing }">
                {{ playing ? 'auto' : 'manual' }}
              </span>
            </div>
            <pre class="term-body"><span v-for="(line, i) in trace" :key="`${run}-${i}`" class="line"><span class="p">{{ '› ' }}</span>{{ line }}</span><span class="cursor">▋</span></pre>
          </div>
        </div>
      </div>
    </section>

    <section class="chain container">
      <div class="eyebrow">how a command runs</div>
      <h2>Watch a command go in. Watch the JSON come back.</h2>
      <p class="section-lead">
        The trace above plays on its own. Click any step below to take control and read
        what that layer does. The command goes inward through blue steps, and the reply
        comes back outward through orange steps.
      </p>

      <div class="chain-grid">
        <div class="lane">
          <div class="lane-title">CALL · inward</div>
          <button
            v-for="(step, i) in steps.filter((s) => s.lane === 'call')"
            :key="'c' + i"
            class="step call-step"
            :class="{ active: current === i }"
            @click="select(i)"
          >
            <span class="num">{{ i + 1 }}</span>{{ step.label }}
          </button>
        </div>

        <div class="lane">
          <div class="lane-title">RESULT · outward</div>
          <button
            v-for="(step, i) in steps.filter((s) => s.lane === 'result')"
            :key="'r' + i"
            class="step result-step"
            :class="{ active: current === i + 4 }"
            @click="select(i + 4)"
          >
            <span class="num">{{ i + 5 }}</span>{{ step.label }}
          </button>
        </div>
      </div>

      <div class="detail">
        <div>
          <h3>{{ active.title }}</h3>
          <p>{{ active.detail }}</p>
        </div>
        <code>{{ active.flags }}</code>
      </div>

      <div class="code-preview">
        <div class="code-head">
          <span class="code-file">src/main.zig</span>
          <span class="code-note">real API · copy and run</span>
        </div>
        <div v-html="landingCodeHtml"></div>
      </div>

      <p class="short-note">
        The first command does more than send JSON: it connects, runs the hello
        handshake and authenticates. The command is encoded as BSON and sent as one
        OP_MSG message. A mutex keeps one connection safe to share. Errors are both
        returned as Zig errors and recorded as a class in <code>lastError()</code>.
      </p>
    </section>

    <section class="cards container">
      <div class="card">
        <h3>Two clear layers</h3>
        <p><code>Connection</code> sends raw commands; <code>MongoDB</code> adds get, put, delete, query and dropCollection.</p>
      </div>
      <div class="card">
        <h3>Caller-owned state</h3>
        <p>You supply the allocator and <code>std.Io</code>. The client copies config strings; you free the JSON replies.</p>
      </div>
      <div class="card">
        <h3>Pinned toolchain</h3>
        <p>Zig 0.17.0 in CI and locally. The same checks run in both places.</p>
      </div>
      <div class="card">
        <h3>Tested by default</h3>
        <p><code>zig build test</code> runs in Debug and ReleaseSafe. Live and TLS round trips are opt-in.</p>
      </div>
    </section>

    <section class="more container">
      <div class="eyebrow">keep going</div>
      <h2>Pick the page that matches your week</h2>
      <p class="section-lead">
        Three short paths. Each one ends with material you can use in a review, not
        just a list of API names.
      </p>

      <div class="paths">
        <a class="path" href="/guide">
          <span class="eyebrow">beginner</span>
          <h3>Learn the basics</h3>
          <p>Set up the module, construct a client and send a ping command.</p>
          <span class="path-meta">Guide → Examples</span>
        </a>

        <a class="path" href="/architecture">
          <span class="eyebrow">intermediate</span>
          <h3>Understand the wire</h3>
          <p>Follow one OP_MSG command and learn the BSON and JSON rules.</p>
          <span class="path-meta">Architecture → API</span>
        </a>

        <a class="path" href="/operations">
          <span class="eyebrow">shipping</span>
          <h3>Run and operate</h3>
          <p>Build, configure TLS, run gated live tests and troubleshoot.</p>
          <span class="path-meta">Operations → Changelog</span>
        </a>
      </div>

      <div class="verify">
        <div>
          <div class="eyebrow">verify locally</div>
          <h3>The same gates as CI</h3>
          <p>
            Format check, Debug and ReleaseSafe tests, the standalone example build
            and the frozen-lockfile docs build. Every snippet here uses the real API.
          </p>
        </div>
        <div class="term small">
          <div class="term-bar">
            <span class="dot r"></span><span class="dot y"></span><span class="dot g"></span>
            <span class="term-title">shell</span>
          </div>
          <pre class="term-body"><span class="line"><span class="p">$ </span>zig build test</span><span class="line ok">Debug + ReleaseSafe</span><span class="line"><span class="p">$ </span>cd examples/mongodb-basic &amp;&amp; zig build</span><span class="line ok">example OK</span><span class="line"><span class="p">$ </span>bun run docs:build</span><span class="line ok">docs OK</span></pre>
        </div>
      </div>
    </section>
  </div>
</template>
