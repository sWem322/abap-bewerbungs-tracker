/** Calculated fields and helpers shared by the mock data files. */
const { randomUUID } = require('node:crypto');
const abapCore = require('./abapCore');
const codes = require('./codes');
const companies = require('../webapp/localService/data/Company.json');

const DAY = 24 * 60 * 60 * 1000;

/** Demo dates are stored as "days ago" so that the list always looks current. */
function daysAgo(days) {
    return days === undefined ? null : new Date(Date.parse(abapCore.today()) - days * DAY).toISOString().slice(0, 10);
}

function enrichApplication(application) {
    const actions = abapCore.getAllowedActions(application.Status);
    const isFinal = abapCore.isFinal(application.Status);
    const canHaveInterviews = actions.includes('INVITE');
    // Unsaved changes have not been checked yet, so actions need a saved application
    const isActionAllowed = (action) => application.IsActiveEntity === true && actions.includes(action);
    return Object.assign(application, {
        CompanyName: companies.find((company) => company.CompanyUUID === application.CompanyUUID)?.Name ?? '',
        StatusText: codes.Status[application.Status] ?? '',
        StatusCriticality: { O: 3, I: 2, R: 1 }[application.Status] ?? 0,
        WorkModelText: codes.WorkModel[application.WorkModel] ?? '',
        SourceName: codes.Source[application.Source] ?? '',
        DaysSinceSubmitted: application.SubmittedOn
            ? Math.round((Date.parse(abapCore.today()) - Date.parse(application.SubmittedOn)) / DAY)
            : null,
        __OperationControl: {
            submit: isActionAllowed('SUBMIT'),
            invite: isActionAllowed('INVITE'),
            offer: isActionAllowed('OFFER'),
            reject: isActionAllowed('REJECT'),
            withdraw: isActionAllowed('WITHDRAW'),
            Edit: !isFinal
        },
        __EntityControl: { Updatable: !isFinal, Deletable: application.Status === 'D' },
        __InterviewControl: { Insertable: canHaveInterviews }
    });
}

function enrichInterview(interview) {
    return Object.assign(interview, {
        InterviewTypeText: codes.InterviewType[interview.InterviewType] ?? '',
        ResultText: codes.InterviewResult[interview.Result] ?? '',
        ResultCriticality: { P: 3, N: 1 }[interview.Result] ?? 0
    });
}

/** Like the determinations setRoundNo and setDefaultResult */
function newInterview(data, existingInterviews) {
    const highestRound = Math.max(0, ...existingInterviews.map(({ RoundNo }) => RoundNo ?? 0));
    return enrichInterview({
        InterviewUUID: randomUUID(),
        InterviewTime: null,
        Interviewer: '',
        Notes: '',
        HasActiveEntity: false,
        HasDraftEntity: false,
        DraftAdministrativeData: null,
        ...data,
        RoundNo: highestRound + 1,
        Result: data.Result || 'O'
    });
}

/** Converts messages to an OData error. Targets are relative to the bound entity. */
function toODataError(messages, bindingParameter = '') {
    const convert = ({ code, text, target }) => ({
        code,
        message: text,
        ...(target ? { target: bindingParameter + target } : {}),
        '@Common.numericSeverity': 4
    });
    const [first, ...others] = messages.map(convert);
    return { error: { ...first, details: others } };
}

module.exports = { daysAgo, enrichApplication, enrichInterview, newInterview, toODataError };
