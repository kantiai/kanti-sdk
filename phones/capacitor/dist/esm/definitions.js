export class KantiError extends Error {
    constructor(code, message) {
        super(message);
        this.name = "KantiError";
        this.code = code;
    }
}
