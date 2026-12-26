const abapCore = require('../../../server/abapCore');
const { daysAgo, enrichApplication, newInterview, toODataError } = require('../../../server/model');
const companies = require('./Company.json');
const seed = require('./Application.seed.json');

const changedNow = () => ({ LocalLastChangedAt: new Date().toISOString(), LocalLastChangedBy: 'DEMO' });
const isError = ({ severity }) => severity === 'E';

module.exports = {
    getInitialDataSet() {
        return seed.map(({ submittedDaysAgo, followUpInDays, createdDaysAgo, ...application }) =>
            enrichApplication({
                SalaryExpectation: null,
                CurrencyCode: 'EUR',
                ...application,
                SubmittedOn: daysAgo(submittedDaysAgo),
                FollowUpOn: followUpInDays === undefined ? null : daysAgo(-followUpInDays),
                LocalCreatedBy: 'DEMO',
                LocalCreatedAt: `${daysAgo(createdDaysAgo ?? submittedDaysAgo ?? 0)}T08:00:00Z`,
                LocalLastChangedBy: 'DEMO',
                LocalLastChangedAt: `${daysAgo(0)}T08:00:00Z`,
                IsActiveEntity: true,
                HasActiveEntity: false,
                HasDraftEntity: false,
                DraftAdministrativeData: null
            })
        );
    },

    /** The mock server would fill dates with today and numbers with 0 */
    getEmptyObject(odataRequest) {
        const empty = Object.fromEntries(['SubmittedOn', 'FollowUpOn', 'SalaryExpectation', 'DaysSinceSubmitted'].map((field) => [field, null]));
        return { ...this.base.getEmptyObject(odataRequest), ...empty };
    },

    /** Like the determination setInitialValues */
    async onBeforeAddEntry(_keys, data) {
        data.Status ||= 'D';
        data.CurrencyCode ||= 'EUR';
        enrichApplication(data);
    },

    async onAfterUpdateEntry(keys, _data, odataRequest) {
        await this.refresh(keys, {}, odataRequest);
    },

    async refresh(keys, changes, odataRequest) {
        const [current] = await this.base.fetchEntries(keys, odataRequest);
        const updated = enrichApplication({ ...current, ...changes });
        await this.base.updateEntry(keys, updated, odataRequest);
        return updated;
    },

    fail(messages) {
        this.throwError(messages[0].text, 400, toODataError(messages, '_it/'));
    },

    /** Feature control also applies to requests that do not come from the screen */
    failNotAllowed(action, { Status }) {
        this.fail([abapCore.message('001', 'E', action, Status)]);
    },

    async removeEntry(keys, odataRequest) {
        const [current] = await this.base.fetchEntries(keys, odataRequest);
        if (current?.IsActiveEntity && !current.__EntityControl.Deletable) {
            this.failNotAllowed('DELETE', current);
        }
        return this.base.removeEntry(keys, odataRequest);
    },

    /** Like validations on save: they run before the draft is activated */
    async onBeforeAction(action, actionData, keys, odataRequest) {
        const [draft] = await this.base.fetchEntries(keys, odataRequest);
        if (action.name === 'Edit' && !draft.__OperationControl.Edit) {
            this.failNotAllowed('EDIT', draft);
        }
        if (action.name !== 'Activate') {
            return actionData;
        }
        const messages = await abapCore.checkApplication(draft);
        if (!companies.some(({ CompanyUUID }) => CompanyUUID === draft.CompanyUUID)) {
            messages.unshift({ ...abapCore.message('002', 'E'), target: 'CompanyUUID' });
        }
        const activeInterviews = await this.getInterviews({ ...keys, IsActiveEntity: true }, odataRequest);
        for (const interview of await this.getInterviews(keys, odataRequest)) {
            const active = activeInterviews.find(({ InterviewUUID }) => InterviewUUID === interview.InterviewUUID);
            const isUnchanged = ['InterviewDate', 'InterviewType'].every((field) => active?.[field] === interview[field]);
            if (isUnchanged) {
                continue;
            }
            messages.push(
                ...(await abapCore.checkInterview(interview, draft.SubmittedOn)).map((message) => ({
                    ...message,
                    target: ''
                }))
            );
        }
        if (messages.some(isError)) {
            this.fail(messages.filter(isError));
        }
        messages.forEach(({ text }) => odataRequest.addMessage('ZYM_BEWERBUNG/008', text, 3, ''));

        const changes = changedNow();
        if (!draft.ApplId) {
            const all = await this.base.getAllEntries(odataRequest);
            const highest = Math.max(0, ...all.map(({ ApplId }) => Number(ApplId ?? 0)));
            changes.ApplId = String(highest + 1).padStart(8, '0');
            changes.LocalCreatedAt = changes.LocalLastChangedAt;
            changes.LocalCreatedBy = 'DEMO';
        }
        await this.refresh(keys, changes, odataRequest);
        return actionData;
    },

    /** Edit and Activate copy the entry, so the calculated fields of the copy are outdated */
    async onAfterAction(action, _actionData, keys, response, odataRequest) {
        if (action.name !== 'Edit' && action.name !== 'Activate') {
            return response;
        }
        const data = await response;
        const copy = { ApplUUID: keys.ApplUUID, IsActiveEntity: action.name === 'Activate' };
        const { __OperationControl, __EntityControl, __InterviewControl } = await this.refresh(copy, {}, odataRequest);
        return { ...data, __OperationControl, __EntityControl, __InterviewControl };
    },

    async getInterviews({ ApplUUID, IsActiveEntity }, odataRequest) {
        const interviews = await this.base.getEntityInterface('Interview');
        const all = await interviews.getAllEntries(odataRequest);
        return all.filter(
            (interview) => interview.ApplUUID === ApplUUID && String(interview.IsActiveEntity) === String(IsActiveEntity)
        );
    },

    async executeAction(action, actionData, keys, odataRequest) {
        const [application] = await this.base.fetchEntries(keys, odataRequest);
        const next = await abapCore.getNextStatus(application.Status, action.name.toUpperCase());
        const changes = { Status: next.status, ...changedNow() };
        const messages = next.messages;

        if (!messages.length && action.name === 'submit') {
            const check = await abapCore.checkSubmittedOn(actionData.SubmittedOn);
            changes.SubmittedOn = check.submittedOn;
            messages.push(...check.messages);
        }
        if (!messages.length && action.name === 'invite') {
            messages.push(...(await abapCore.checkInterview(actionData, application.SubmittedOn)));
        }
        if (!messages.length && action.name === 'offer') {
            const interviews = await this.getInterviews(keys, odataRequest);
            messages.push(...(await abapCore.checkOffer(interviews.map(({ Result }) => Result))));
        }
        if (messages.some(isError)) {
            // Parameters belong to the action dialog, not to the entity
            this.throwError(messages[0].text, 400, toODataError(messages.filter(isError)));
        }
        if (action.name === 'invite') {
            const interviews = await this.base.getEntityInterface('Interview');
            const { InterviewDate, InterviewTime, InterviewType, Interviewer } = actionData;
            const interview = newInterview(
                { InterviewDate, InterviewTime, InterviewType, Interviewer, ApplUUID: keys.ApplUUID },
                await this.getInterviews(keys, odataRequest)
            );
            interview.IsActiveEntity = application.IsActiveEntity;
            await interviews.addEntry(interview, odataRequest);
        }
        messages.forEach(({ code, text }) => odataRequest.addMessage(code, text, 3, ''));
        if (action.name === 'submit') {
            const { code, text } = abapCore.message('013', 'S', Number(application.ApplId));
            odataRequest.addMessage(code, text, 1, '');
        }
        return this.refresh(keys, changes, odataRequest);
    }
};
