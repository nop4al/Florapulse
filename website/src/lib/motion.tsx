"use client";

import React, { type ReactNode, useRef } from "react";
import {
  AnimatePresence,
  motion,
  useMotionValue,
  useSpring,
} from "framer-motion";

export const AGRI_EASE = [0.22, 1, 0.36, 1] as const;

export const AGRI_SPRING = {
  type: "spring" as const,
  stiffness: 320,
  damping: 30,
  mass: 0.9,
};

export const AGRI_TACTILE = {
  type: "spring" as const,
  stiffness: 460,
  damping: 32,
};

export function NumberRoll({
  value,
  suffix = "",
}: {
  value: number | string;
  suffix?: string;
}) {
  return (
    <span className="number-roll num">
      <AnimatePresence mode="popLayout" initial={false}>
        <motion.span
          key={String(value)}
          initial={{ y: 12, opacity: 0 }}
          animate={{ y: 0, opacity: 1 }}
          exit={{ y: -12, opacity: 0 }}
          transition={{ duration: 0.24, ease: AGRI_EASE }}
          className="number-roll__val"
        >
          {value}
        </motion.span>
      </AnimatePresence>
      {suffix ? <span>{suffix}</span> : null}
    </span>
  );
}

export function MagneticWrap({
  children,
  className = "",
}: {
  children: ReactNode;
  className?: string;
}) {
  const wrapRef = useRef<HTMLDivElement>(null);
  const rawX = useMotionValue(0);
  const rawY = useMotionValue(0);
  const x = useSpring(rawX, { stiffness: 320, damping: 24 });
  const y = useSpring(rawY, { stiffness: 320, damping: 24 });

  const handlePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (e.pointerType !== "mouse" || !wrapRef.current) return;
    const rect = wrapRef.current.getBoundingClientRect();
    if (!rect.width || !rect.height) return;
    const offsetX = ((e.clientX - rect.left) / rect.width - 0.5) * 8;
    const offsetY = ((e.clientY - rect.top) / rect.height - 0.5) * 6;
    rawX.set(Math.max(-4, Math.min(4, offsetX)));
    rawY.set(Math.max(-3, Math.min(3, offsetY)));
  };

  const handlePointerLeave = () => {
    rawX.set(0);
    rawY.set(0);
  };

  return (
    <motion.div
      ref={wrapRef}
      style={{ x, y }}
      onPointerMove={handlePointerMove}
      onPointerLeave={handlePointerLeave}
      className={className ? `magnetic-wrap ${className}` : "magnetic-wrap"}
    >
      {children}
    </motion.div>
  );
}
