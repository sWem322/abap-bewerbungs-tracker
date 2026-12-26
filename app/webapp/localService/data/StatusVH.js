const codes = require('../../../server/codes');

module.exports = {
    getInitialDataSet: () => Object.entries(codes.Status).map(([Code, Name]) => ({ Code, Name }))
};
