const { daysAgo, enrichInterview, newInterview } = require('../../../server/model');
const seed = require('./Interview.seed.json');

module.exports = {
    getInitialDataSet() {
        return seed.map(({ daysAgo: days, ...interview }) =>
            enrichInterview({
                Notes: '',
                ...interview,
                InterviewDate: daysAgo(days),
                IsActiveEntity: true,
                HasActiveEntity: false,
                HasDraftEntity: false,
                DraftAdministrativeData: null
            })
        );
    },

    /** The mock server would fill dates with today and numbers with 0 */
    getEmptyObject(odataRequest) {
        const empty = Object.fromEntries(['InterviewDate', 'InterviewTime'].map((field) => [field, null]));
        return { ...this.base.getEmptyObject(odataRequest), ...empty };
    },

    async onBeforeAddEntry(_keys, data, odataRequest) {
        const all = await this.base.getAllEntries(odataRequest);
        const siblings = all.filter(
            ({ ApplUUID, IsActiveEntity }) => ApplUUID === data.ApplUUID && IsActiveEntity === data.IsActiveEntity
        );
        const { RoundNo, Result, InterviewTypeText, ResultText, ResultCriticality } = newInterview(data, siblings);
        Object.assign(data, { RoundNo, Result, InterviewTypeText, ResultText, ResultCriticality });
    },

    async onAfterUpdateEntry(keys, _data, odataRequest) {
        const [current] = await this.base.fetchEntries(keys, odataRequest);
        await this.base.updateEntry(keys, enrichInterview({ ...current }), odataRequest);
    }
};
