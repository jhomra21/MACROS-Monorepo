import React from "react";
import { AbsoluteFill } from "remotion";
import { fontFamily } from "./font";
import { RingsMark } from "./rings-mark";
import { STYLE } from "./styles";
import { Reveal } from "./text";

/** The MACROS end card: rings mark, name and a short call to action. With `children` (a phone) the text moves up to make room for it. */
export const LessonEndCard: React.FC<{ cta: string; children?: React.ReactNode }> = ({ cta, children }) => {
  const withPhone = children !== undefined;
  return <AbsoluteFill style={{ alignItems: "center", justifyContent: withPhone ? "flex-start" : "center", paddingTop: withPhone ? 190 : 0, color: STYLE.text, fontFamily }}>
    <Reveal at={0} style={{ marginBottom: withPhone ? 16 : 55 }}><RingsMark scale={withPhone ? 0.5 : 1} /></Reveal>
    <Reveal at={0.25} style={{ fontSize: withPhone ? 100 : STYLE.headSize, fontWeight: 700, letterSpacing: "-0.04em", lineHeight: 1.05 }}>MACROS</Reveal>
    <Reveal at={0.5} style={{ marginTop: withPhone ? 10 : 38, width: 800, textAlign: "center", textWrap: "balance" }}>
      <div style={{ fontSize: withPhone ? 54 : 58, fontWeight: 700, letterSpacing: "-0.02em", lineHeight: 1.1 }}>{cta}</div>
    </Reveal>
    {withPhone ? children : <Reveal at={0.9} style={{ position: "absolute", top: 1330, fontSize: 40, fontWeight: 500 }}>macrosios.com</Reveal>}
  </AbsoluteFill>;
};
