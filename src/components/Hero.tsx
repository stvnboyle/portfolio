"use client";

import { useEffect, useRef, useState } from "react";
import type { SceneStats } from "@/gfx/scene";
import { INTRO, startAgents } from "@/gfx/agents";
import { profile } from "@/data/profile";
import { WebVitals } from "./WebVitals";
import { Spinner } from "./Spinner";

/** Craig Reynolds' boids, the flocking model the swarm's first three terms come from. */
const BOIDS_URL = "https://www.red3d.com/cwr/boids/";

/** The swarm's stats (gfx/agents.ts), shown as placeholders until its first readout. */
const PENDING_STATS = ["agents", "working", "done"];

type FieldState = { kind: "starting" } | { kind: "live"; status: SceneStats | null } | { kind: "unsupported" };

export function Hero() {
  const heroRef = useRef<HTMLElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const [field, setField] = useState<FieldState>({ kind: "starting" });

  useEffect(() => {
    const hero = heroRef.current;
    const canvas = canvasRef.current;
    if (!hero || !canvas) return;

    return startAgents(canvas, hero, {
      onLive: () => setField({ kind: "live", status: null }),
      onStatus: (status) => setField({ kind: "live", status }),
      onUnsupported: (reason) => {
        console.info(`[hero] falling back to a static preview: ${reason}`);
        setField({ kind: "unsupported" });
      },
    });
  }, []);

  const unsupported = field.kind === "unsupported";
  const status = field.kind === "live" ? field.status : null;

  return (
    // With an intro (INTRO in gfx/agents.ts), data-intro starts "pending" (the name hidden) and the
    // swarm moves it to "etching" and then "done"; with none, the name is there from the first paint.
    <section
      className="hero"
      id="top"
      ref={heroRef}
      data-field={field.kind}
      data-intro={INTRO === "none" ? "done" : "pending"}
    >
      <canvas ref={canvasRef} className="hero__canvas" aria-hidden />
      {/* Task labels are pinned over the canvas here. */}
      <div className="hero__overlay" aria-hidden />

      <div className="shell hero__inner">
        <WebVitals />
        <p className="hero__eyebrow">{profile.roles.join(" · ")}</p>
        {/* One name to a line. The spaces stay in the text, so it reads and copies as one name. */}
        <h1 className="hero__name">
          {profile.fullName.split(" ").map((part, i) => (
            <span key={part} className="hero__line">
              {i > 0 && " "}
              {part}
            </span>
          ))}
        </h1>
      </div>

      <div className="shell hero__hud">
        <p className="hud__equation">
          <a
            className="hud__formula"
            href={BOIDS_URL}
            target="_blank"
            rel="noopener noreferrer"
            aria-label="Boids, Craig Reynolds' flocking model (opens in a new tab)"
          >
            {/* As agents.wgsl steers them: boids plus an orbit round the nearest task. */}
            v̇ᵢ = a·sepᵢ + b·alignᵢ + c·cohᵢ + d·orbitₖ(xᵢ)
            <span aria-hidden> ↗</span>
          </a>
          <span aria-hidden>{unsupported ? "static preview" : "boids, reynolds ’87 · click to post a task"}</span>
        </p>
        <dl className="hud" aria-hidden>
          <div data-stat="runtime">
            <dt>runtime</dt>
            <dd>{unsupported ? "no webgpu" : field.kind === "starting" ? <Spinner label="probing" /> : "vgpu · webgpu"}</dd>
          </div>
          {status
            ? status.stats.map(([label, value]) => (
                <div key={label} data-stat="count">
                  <dt>{label}</dt>
                  <dd>{value}</dd>
                </div>
              ))
            : !unsupported &&
              PENDING_STATS.map((label) => (
                <div key={label} data-stat="count">
                  <dt>{label}</dt>
                  <dd>
                    <Spinner label="" />
                  </dd>
                </div>
              ))}
          <div data-stat="frame">
            <dt>frame</dt>
            <dd>{status ? `${status.fps} fps` : unsupported ? "—" : <Spinner label="fps" />}</dd>
          </div>
        </dl>
      </div>
    </section>
  );
}
