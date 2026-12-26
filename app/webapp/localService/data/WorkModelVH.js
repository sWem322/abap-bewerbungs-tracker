const codes = require('../../../server/codes');

module.exports = {
    getInitialDataSet: () => Object.entries(codes.WorkModel).map(([Code, Name]) => ({ Code, Name }))
};
