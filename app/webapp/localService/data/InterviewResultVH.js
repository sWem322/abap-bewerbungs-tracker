const codes = require('../../../server/codes');

module.exports = {
    getInitialDataSet: () => Object.entries(codes.InterviewResult).map(([Code, Name]) => ({ Code, Name }))
};
