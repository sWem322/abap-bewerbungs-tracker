/** Runs the main scenario against the mock service. Needs the transpiled classes in /output. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { spawn } = require('node:child_process');
const path = require('node:path');

const PORT = 8099;
const SERVICE = `http://localhost:${PORT}/sap/opu/odata4/sap/zym_ui_bewerbung_o4/srvd/sap/zym_ui_bewerbung/0001`;
const NAMESPACE = 'com.sap.gateway.srvd.zym_ui_bewerbung.v0001';
const COMPANY = 'c0000000-0000-4000-8000-000000000001';

const root = path.resolve(__dirname, '../..');
const key = (id, active = true) => `Application(ApplUUID=${id},IsActiveEntity=${active})`;
const demo = (number) => key(`a0000000-0000-4000-8000-${String(number).padStart(12, '0')}`);
const day = (offset) => {
    const date = new Date();
    date.setDate(date.getDate() + offset);
    return [date.getFullYear(), date.getMonth() + 1, date.getDate()].map((n) => String(n).padStart(2, '0')).join('-');
};

let server;

async function request(method, resource, body) {
    const response = await fetch(`${SERVICE}/${resource}`, {
        method,
        headers: { 'content-type': 'application/json' },
        body: body && JSON.stringify(body)
    });
    const text = await response.text();
    return {
        status: response.status,
        data: text ? JSON.parse(text) : undefined,
        messages: JSON.parse(response.headers.get('sap-messages') ?? '[]')
    };
}
const act = (entity, action, parameters = {}) => request('POST', `${entity}/${NAMESPACE}.${action}`, parameters);
const errorCodes = ({ data }) => [data.error, ...data.error.details].map(({ code }) => code.split('/')[1]);

async function createApplication(data) {
    const { data: draft } = await request('POST', 'Application', data);
    return draft.ApplUUID;
}

async function saveApplication(data) {
    const id = await createApplication({ CompanyUUID: COMPANY, PositionTitle: 'Testentwickler', ...data });
    const saved = await act(key(id, false), 'Activate');
    assert.equal(saved.status, 200);
    return id;
}

before(async () => {
    const cli = path.join(root, 'node_modules/@ui5/cli/bin/ui5.cjs');
    server = spawn(process.execPath, [cli, 'serve', '--port', String(PORT)], { cwd: root, stdio: 'ignore' });
    for (let attempt = 0; attempt < 60; attempt++) {
        try {
            if ((await fetch(`${SERVICE}/$metadata`)).ok) {
                return;
            }
        } catch {
            // server is still starting
        }
        await new Promise((resolve) => setTimeout(resolve, 500));
    }
    throw new Error('Mock service did not start');
});
after(() => server.kill());

test('list contains demo data in every status', async () => {
    const { data } = await request('GET', 'Application?$filter=IsActiveEntity eq true');
    assert.deepEqual([...new Set(data.value.map(({ Status }) => Status))].sort(), ['D', 'I', 'O', 'R', 'S', 'W']);
});

test('new application starts empty with status D and EUR', async () => {
    const id = await createApplication({});
    const { data } = await request('GET', key(id, false));
    assert.equal(data.Status, 'D');
    assert.equal(data.CurrencyCode, 'EUR');
    assert.equal(data.SubmittedOn, null);
    assert.equal(data.FollowUpOn, null);
});

test('saving without company and position reports 002 and 003', async () => {
    const id = await createApplication({});
    const result = await act(key(id, false), 'Activate');
    assert.equal(result.status, 400);
    assert.deepEqual(errorCodes(result), ['002', '003']);
});

test('saving with invalid salary, e-mail and link reports 004, 005 and 007', async () => {
    const id = await createApplication({
        CompanyUUID: COMPANY,
        PositionTitle: 'Testentwickler',
        SalaryExpectation: -1,
        ContactEmail: 'abc',
        JobUrl: 'www.example.com'
    });
    assert.deepEqual(errorCodes(await act(key(id, false), 'Activate')), ['004', '005', '007']);
});

test('scenario from draft to offer', async () => {
    const entity = key(await saveApplication());
    const saved = (await request('GET', entity)).data;
    assert.match(saved.ApplId, /^\d{8}$/);

    const submitted = await act(entity, 'submit');
    assert.equal(submitted.data.Status, 'S');
    assert.equal(submitted.data.SubmittedOn, day(0));
    assert.equal(submitted.messages[0].code, 'ZYM_BEWERBUNG/013');
    assert.ok(submitted.data.LocalLastChangedAt > saved.LocalLastChangedAt);

    const interview = { InterviewDate: day(1), InterviewType: 'V', InterviewTime: null, Interviewer: '' };
    assert.equal((await act(entity, 'invite', interview)).data.Status, 'I');
    assert.equal((await act(entity, 'invite', interview)).data.Status, 'I');
    const { data } = await request('GET', `${entity}/_Interview`);
    assert.deepEqual(data.value.map(({ RoundNo }) => RoundNo).sort(), [1, 2]);

    assert.deepEqual(errorCodes(await act(entity, 'offer')), ['006']);

    await act(entity, 'Edit', { PreserveChanges: false });
    const { InterviewUUID } = data.value[0];
    const draft = `Interview(InterviewUUID=${InterviewUUID},IsActiveEntity=false)`;
    assert.equal((await request('PATCH', draft, { Result: 'P' })).status, 200);
    assert.equal((await act(entity.replace('=true', '=false'), 'Activate')).status, 200);

    const offered = await act(entity, 'offer');
    assert.equal(offered.data.Status, 'O');
    const control = (await request('GET', entity)).data.__OperationControl;
    assert.ok(Object.values(control).every((enabled) => enabled === false));
});

test('actions are enabled for saved applications only', async () => {
    const isSubmitEnabled = async (entity) => (await request('GET', entity)).data.__OperationControl.submit;
    const id = await createApplication({ CompanyUUID: COMPANY, PositionTitle: 'Testentwickler' });
    assert.equal(await isSubmitEnabled(key(id, false)), false);

    const saved = await act(key(id, false), 'Activate');
    assert.equal(saved.data.__OperationControl.submit, true);
    assert.equal(await isSubmitEnabled(key(id)), true);

    const edited = await act(key(id), 'Edit', { PreserveChanges: false });
    assert.equal(edited.data.__OperationControl.submit, false);
    assert.equal(await isSubmitEnabled(key(id, false)), false);
});

test('submit accepts a past date and rejects a future date', async () => {
    const entity = key(await saveApplication());
    assert.deepEqual(errorCodes(await act(entity, 'submit', { SubmittedOn: day(1) })), ['014']);
    const { data } = await act(entity, 'submit', { SubmittedOn: day(-10) });
    assert.equal(data.SubmittedOn, day(-10));
    assert.equal(data.DaysSinceSubmitted, 10);
});

test('interview before the application date is an error, in the past a warning', async () => {
    const entity = key(await saveApplication());
    await act(entity, 'submit', { SubmittedOn: day(-10) });
    const invite = (InterviewDate) => act(entity, 'invite', { InterviewDate, InterviewType: 'P' });
    assert.deepEqual(errorCodes(await invite(day(-11))), ['009']);
    const past = await invite(day(-1));
    assert.equal(past.data.Status, 'I');
    assert.equal(past.messages[0].code, 'ZYM_BEWERBUNG/008');
});

test('only drafts can be deleted, final applications cannot be edited', async () => {
    const entity = key(await saveApplication());
    assert.equal((await request('DELETE', entity)).status, 204);

    const submitted = await request('DELETE', demo(7));
    assert.deepEqual(errorCodes(submitted), ['001']);
    assert.equal((await request('GET', demo(7))).status, 200);
    assert.deepEqual(errorCodes(await act(demo(12), 'Edit', { PreserveChanges: false })), ['001']);
});

test('unsaved changes can be discarded', async () => {
    const id = await saveApplication();
    await act(key(id), 'Edit', { PreserveChanges: false });
    await request('PATCH', key(id, false), { PositionTitle: 'Verworfen' });
    assert.ok((await request('DELETE', key(id, false))).status < 300);
    const { data } = await request('GET', key(id));
    assert.equal(data.PositionTitle, 'Testentwickler');
    assert.equal(data.HasDraftEntity, false);
});

test('reject and withdraw lead to a final status', async () => {
    for (const [action, status] of [['reject', 'R'], ['withdraw', 'W']]) {
        const entity = key(await saveApplication());
        await act(entity, 'submit');
        const { data } = await act(entity, action);
        assert.equal(data.Status, status);
        assert.equal(data.__OperationControl.Edit, false);
    }
});

test('interview without date and type cannot be saved', async () => {
    const id = await saveApplication();
    await act(key(id), 'submit');
    assert.deepEqual(errorCodes(await act(key(id), 'invite', { InterviewDate: day(1) })), ['015']);

    await act(key(id), 'Edit', { PreserveChanges: false });
    const interview = (await request('POST', `${key(id, false)}/_Interview`, {})).data;
    assert.equal(interview.InterviewDate, null);
    assert.deepEqual(errorCodes(await act(key(id, false), 'Activate')), ['015']);

    const draft = `Interview(InterviewUUID=${interview.InterviewUUID},IsActiveEntity=false)`;
    await request('PATCH', draft, { InterviewDate: day(1), InterviewType: 'P' });
    assert.equal((await act(key(id, false), 'Activate')).status, 200);
});

test('forbidden transitions report 001', async () => {
    assert.deepEqual(errorCodes(await act(demo(12), 'submit')), ['001']);
    assert.deepEqual(errorCodes(await act(demo(10), 'offer')), ['001']);
});
