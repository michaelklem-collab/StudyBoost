/** Where this copy of the app runs, and what that means for people using it. */
/** There is a server to talk to: accounts, sync, community and Claude depend on one. */
export const SERVER = !__PAGE__ && (!__NATIVE__ || __API__ !== '');
/** The address other people and other apps can open. */
export const home = () => __API__ || location.origin;
export const SETTINGS_PLACE = __NATIVE__ ? 'your phone’s settings' : 'your browser settings';
