const abapCore = require('./abapCore');

// The middleware answers no request itself, it only prepares the ABAP runtime.
module.exports = async function () {
    await abapCore.load();
    return (_req, _res, next) => next();
};
