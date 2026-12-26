import type { Bridge } from '@tensile/mobile';
export type { Notice, Place } from '@tensile/mobile';

/** The phone's own features, in the iPhone and Android apps. Undefined everywhere else. */
export let native: Bridge | undefined;
export const startNative = async () => { if (!__NATIVE__) return; native = (await import('@tensile/mobile')).bridge; await native.start(); };
