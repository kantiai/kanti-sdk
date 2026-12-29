"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.KantiError = void 0;
class KantiError extends Error {
    constructor(code, message) {
        super(message);
        this.name = "KantiError";
        this.code = code;
    }
}
exports.KantiError = KantiError;
