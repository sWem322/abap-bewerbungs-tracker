/** Fixed values, will come from ABAP domains once the data model exists. */
module.exports = {
    Status: { D: 'Entwurf', S: 'Beworben', I: 'Eingeladen', O: 'Angebot', R: 'Abgesagt', W: 'Nicht weiterverfolgt' },
    InterviewType: { P: 'Telefon', V: 'Video', O: 'Vor Ort', T: 'Fachtest' },
    InterviewResult: { O: 'Offen', P: 'Positiv', N: 'Negativ' },
    WorkModel: { O: 'Vor Ort', H: 'Hybrid', R: 'Remote' },
    Source: {
        LI: 'LinkedIn',
        XI: 'XING',
        SS: 'StepStone',
        IN: 'Indeed',
        AA: 'Arbeitsagentur',
        EM: 'Empfehlung',
        WS: 'Firmenwebsite'
    }
};
