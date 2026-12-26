/** True in the build that runs as a single private page, without our server. */
declare const __PAGE__: boolean;
/** True in the build that goes inside the iPhone and Android apps. */
declare const __NATIVE__: boolean;
/** The server's address, for builds that aren't served by it. Empty when there is none. */
declare const __API__: string;
declare const __VERSION__: string;
