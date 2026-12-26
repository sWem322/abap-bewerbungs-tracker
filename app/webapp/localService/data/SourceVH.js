const codes = require('../../../server/codes');

module.exports = {
    getInitialDataSet: () => Object.entries(codes.Source).map(([Code, Name]) => ({ Code, Name }))
};
