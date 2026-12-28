#ifndef PRISM_ENGINE_74_H
#define PRISM_ENGINE_74_H
/* Build 74. This file is shared by the Swift launcher and portable tests.
   Mode numbers are the indexes in Engine74.modes. Steam is a launch path,
   not a claim about the renderer that Windows ultimately loads. */
enum { P74_NONE, P74_STEAM, P74_VK32, P74_GL32, P74_UNITY, P74_WINE, P74_METAL };
static inline int pce74_bit(int n) {
    return n>=P74_STEAM && n<=P74_METAL ? (1<<n) : 0;
}
static inline int pce74_route(int width,int api,int candidates,int rejected,
                              int manual,int verified,int hint,int unityRecovery,int steamOnly) {
    int available=candidates & 126;
    if(steamOnly || (width!=32 && width!=64) || api==12) available &= pce74_bit(P74_STEAM);
    if(width!=32) available &= ~pce74_bit(P74_VK32);
    if(width!=64) available &= ~pce74_bit(P74_METAL);
    if(manual) return available & pce74_bit(manual) ? manual : P74_NONE;
    available &= ~rejected;
    if(available & pce74_bit(verified)) return verified;
    if(width==32 && (api==9 || api==11)) {
        if(api==11 && unityRecovery && (available & pce74_bit(P74_UNITY))) return P74_UNITY;
        if((hint==P74_VK32 || hint==P74_GL32) && (available & pce74_bit(hint))) return hint;
        if(available & pce74_bit(P74_VK32)) return P74_VK32;
        if(available & pce74_bit(P74_GL32)) return P74_GL32;
    }
    if(available & pce74_bit(P74_STEAM)) return P74_STEAM;
    if(width==64 && api==11 && (available & pce74_bit(P74_WINE))) return P74_WINE;
    return P74_NONE;
}
/* Require a failed exit with attributable device-init evidence. Do not
   treat clean exits, a hidden window or a late crash as permission to retry. */
static inline int pce74_retry(int priorAttempts,int elapsedMs,int failed,int graphics,
                              int allExited,int windowSeen,int stopped,int forbidden,
                              int sameContext,int enabled,int repeated) {
    return priorAttempts==0 && elapsedMs>=0 && elapsedMs<45000 && failed && graphics &&
        allExited && !windowSeen && !stopped && !forbidden && sameContext && enabled && !repeated;
}
#endif
