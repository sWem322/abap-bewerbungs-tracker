/**
 * Bridge between the mock server and the transpiled ABAP classes.
 * Status rules, input checks and message texts come from /src, not from this file.
 */
const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

const root = path.resolve(__dirname, '../..');
const MESSAGE_CLASS = 'ZYM_BEWERBUNG';

let statusModel;
let rules;
const allowedActions = {};
const finalStatuses = new Set();
const messageTexts = readMessageTexts();

function readMessageTexts() {
    const xml = fs.readFileSync(path.join(root, 'src/zym_bewerbung.msag.xml'), 'utf8');
    const texts = {};
    for (const [, number, text] of xml.matchAll(/<MSGNR>(\d+)<\/MSGNR>\s*<TEXT>(.*?)<\/TEXT>/g)) {
        texts[number] = text.replaceAll('&amp;', '&');
    }
    return texts;
}

async function load() {
    if (statusModel) {
        return;
    }
    const generated = (file) => import(pathToFileURL(path.join(root, 'output', file)).href);
    await generated('init.mjs').then((init) => init.initializeABAP());
    const { zcl_ym_appl_status: StatusModel } = await generated('project/zcl_ym_appl_status.clas.mjs');
    const { zcl_ym_appl_rules: Rules } = await generated('project/zcl_ym_appl_rules.clas.mjs');
    rules = await new Rules().constructor_({});
    const model = await new StatusModel().constructor_({});

    for (const constant of Object.values(StatusModel.status.get())) {
        const status = constant.get();
        const actions = await model.get_allowed_actions({ status });
        allowedActions[status] = actions.array().map((action) => action.get().trim());
        if ((await model.is_final({ status })).get() === 'X') {
            finalStatuses.add(status);
        }
    }
    statusModel = model;
}

function message(number, severity, ...values) {
    const text = values.reduce((result, value, index) => result.replace(`&${index + 1}`, value), messageTexts[number]);
    return { code: `${MESSAGE_CLASS}/${number}`, severity, text };
}

function toMessages(findings, target) {
    return findings.array().map((row) => {
        const { number, severity, value } = row.get();
        return { ...message(number.get(), severity.get(), value.get()), target };
    });
}

/** 2026-03-10 to 20260310, empty dates become the ABAP initial value */
const toAbapDate = (date) => (date ? date.replaceAll('-', '') : '00000000');
const toODataDate = (date) => `${date.slice(0, 4)}-${date.slice(4, 6)}-${date.slice(6, 8)}`;

function today() {
    const now = new Date();
    return [now.getFullYear(), now.getMonth() + 1, now.getDate()].map((part) => String(part).padStart(2, '0')).join('-');
}

async function getNextStatus(status, action) {
    try {
        return { status: (await statusModel.get_next_status({ status, action })).get(), messages: [] };
    } catch (error) {
        if (error?.constructor?.name !== 'zcx_ym_invalid_transition') {
            throw error;
        }
        return { messages: [message('001', 'E', action, status)] };
    }
}

async function checkSubmittedOn(requested) {
    const result = await rules.determine_submitted_on({ requested: toAbapDate(requested), today: toAbapDate(today()) });
    const submittedOn = result.get();
    const findings = await rules.check_submitted_on({ submitted_on: submittedOn, today: toAbapDate(today()) });
    return { submittedOn: toODataDate(submittedOn), messages: toMessages(findings, 'SubmittedOn') };
}

async function checkInterview({ InterviewDate, InterviewType }, submittedOn) {
    const incomplete = await rules.check_interview_complete({
        interview_date: toAbapDate(InterviewDate),
        interview_type: InterviewType ?? ''
    });
    const findings = await rules.check_interview_date({
        interview_date: toAbapDate(InterviewDate),
        submitted_on: toAbapDate(submittedOn),
        today: toAbapDate(today())
    });
    return [
        ...toMessages(incomplete, InterviewDate ? 'InterviewType' : 'InterviewDate'),
        ...toMessages(findings, 'InterviewDate')
    ];
}

async function checkOffer(interviewResults) {
    const abap = globalThis.abap;
    const results = abap.types.TableFactory.construct(new abap.types.Character(1), { withHeader: false });
    interviewResults.forEach((result) => results.append(new abap.types.Character(1).set(result)));
    return toMessages(await rules.check_offer({ interview_results: results }), '');
}

async function checkApplication(application) {
    return [
        ...toMessages(await rules.check_position({ position_title: application.PositionTitle ?? '' }), 'PositionTitle'),
        ...toMessages(
            await rules.check_salary({
                amount: String(application.SalaryExpectation ?? 0),
                currency: application.CurrencyCode ?? ''
            }),
            'SalaryExpectation'
        ),
        ...toMessages(await rules.check_email({ email: application.ContactEmail ?? '' }), 'ContactEmail'),
        ...toMessages(await rules.check_job_url({ job_url: application.JobUrl ?? '' }), 'JobUrl')
    ];
}

module.exports = {
    load,
    message,
    today,
    getNextStatus,
    checkSubmittedOn,
    checkInterview,
    checkOffer,
    checkApplication,
    getAllowedActions: (status) => allowedActions[status] ?? [],
    isFinal: (status) => finalStatuses.has(status)
};
