const codes = require('../../../server/codes');

module.exports = {
    getInitialDataSet: () => Object.entries(codes.InterviewType).map(([Code, Name]) => ({ Code, Name }))
};
