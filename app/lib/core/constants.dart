/// 24 hours expressed in milliseconds.
const int dayInMs = 24 * 3600 * 1000;

/// Approximate kcal per kg of body weight change.
const double kcalPerKg = 7700;

/// Lowest weight in kg accepted by manual keyboard entry.
///
/// Manual entry is an alternative to scrolling the ruler, so it spans the
/// same range: the ruler starts at zero, and so does typing.
const double minWeightKg = 0;

/// Widest weight in kg the manual entry field reserves room for.
///
/// The ruler has no upper end, so neither has typing: this is not a limit on
/// the value but the digit budget of the input field, which needs a fixed
/// width so it does not resize with every keystroke. It caps typed input
/// only in the sense that no more digits than these fit.
const double maxWeightKg = 500;

/// Weights in kg are rounded to multiples of one over this factor.
///
/// Ten decimals hold every lb or st entry exactly, as their kg factors have
/// eight, while the float noise of the conversion is cut off. Dividing by it
/// is exact, multiplying by its inverse would add noise again.
const double weightRoundingFactor = 1e10;

/// Slowest trend still counted as heading towards the target, as a fraction
/// of body weight per day: 0.005 kg/day at 83 kg.
const double minSlopeToTarget = 0.00006;

/// Body mass index a target weight must not go below.
const double minTargetBmi = 18.5;

/// Lowest target weight in kg while the height is not known.
const double minTargetWithoutHeight = 50;

/// Pace in kg a week a new plan starts with.
const double defaultPacePerWeek = 0.5;

/// Weeks whose pace a forecast looks back on, at most and at least.
const int maxForecastWeeks = 8;

/// See [maxForecastWeeks]: fewer do not show how much the pace varies.
const int minForecastWeeks = 3;

/// Least a forecast lets the pace vary, as a fraction of it: even a steady
/// diary does not promise a day.
const double minPaceSpread = 0.1;

/// Days beyond which a forecast says nothing: two years.
const int maxForecastDays = 730;

/// Median gap in days between measurements from which a diary is read as
/// sparse: its rate is then the tissue trend's level change over
/// [sparseRateWindowInDays], which such a diary separates better from the
/// week-scale changes than the slope.
const int sparseGapInDays = 7;

/// Last gaps between measurements whose median decides whether a diary is
/// sparse.
const int sparseGapsCounted = 10;

/// Days over which a sparse diary's rate is read.
const int sparseRateWindowInDays = 14;

/// Tolerance of the maintain goal, relative to its target weight.
const double maintainTolerance = 0.01;

/// Days over which the tissue trend's slope fades.
///
/// Over weeks a slope is set by behaviour, not by the body: it holds, then
/// changes on a date. 30 days gave the best forecasts.
const double tissueSlopeMemoryInDays = 30;

/// Length scale in days of the week-scale changes the curve follows.
const double weekScaleLengthInDays = 7;

/// Length scale in days of water and gut content, which follow what was eaten
/// and relax within about a day (Hall et al. 2011).
const double waterLengthInDays = 1;

/// Prior centre of the week-scale and the water amplitude, as a fraction of
/// body weight: a day-to-day scatter of about 0.6 % (Khosla & Billewicz 1964;
/// Cheuvront et al. 2004), split between the two.
const double amplitudePriorCentre = 0.0042;

/// One prior standard deviation of an amplitude or of the scale error, as a
/// factor either way: the spread between people.
const double priorWidthFactor = 2;

/// Rate of the tissue trend, as a fraction of body weight per day, from which
/// the automatic strength reads a change: 0.5 % a week.
const double changeOnRate = 0.005 / 7;

/// Days the rate stays at [changeOnRate] or more before a change is read.
const int changeOnDays = 3;

/// Days before the rate rose that a change is dated back to, as a diet needs
/// about a week to show in the rate.
const int changeBackDays = 7;

/// Rate below which the automatic strength reads calm: 0.25 % a week.
const double changeOffRate = 0.0025 / 7;

/// Days the rate stays below [changeOffRate] before a change is read as over.
const int changeOffDays = 7;

/// Measurements before the first change can be read.
const int changeFirstMeasurements = 3;

/// Smallest distance of a goal's target in its direction, as a fraction of
/// body weight, that lets the trend follow a change: 0.5 %, what a diet of
/// 0.25 % a week covers in [goalChangeDays].
const double goalSmallestChange = 0.005;

/// Days from setting a goal in which the trend follows a change: long enough
/// for a diet that starts a few days late, short enough not to show a change
/// that never comes.
const int goalChangeDays = 14;

/// Days with measurements before the first refit of the amplitudes and the
/// scale error.
const int firstRefitDays = 5;

/// Days with measurements up to which every new one refits.
const int refitEveryDayUpTo = 60;

/// New days with measurements between two refits after that.
const int refitIntervalDays = 7;

/// Fewest days with measurements for the predictive band.
///
/// On fewer days the noise estimate is too uncertain for a band.
const int minimumDaysForBand = 7;

/// Two-sided z of the 95 % band.
const double z95 = 1.959963984540054;

/// Android application ID, as Health Connect names the origin of a record.
const String applicationId = 'io.github.pinetheapple.pinetrale';

/// Source repository of this fork.
const String repositoryUrl = 'https://github.com/PinetheApple/trale';

/// Privacy policy of this app.
const String privacyPolicyUrl =
    '$repositoryUrl/blob/main/docs/privacy_policy.html';

/// Where trale, and with it this app, is translated.
const String translationUrl = 'https://hosted.weblate.org/engage/trale/';

/// Donations to the developers of trale.
const String donationUrl = 'https://ko-fi.com/quantumphysique';

/// App name a backup file is marked with; trale's, so its backups import.
const String backupApp = 'trale';

/// Version of the backup format; every change to the format raises it.
const int backupVersion = 1;

/// Longest note that can be typed, in characters: a few sentences.
///
/// Only the field enforces it, so longer notes from a backup stay whole.
const int maxNoteLength = 200;

/// BMI from which a weight counts as underweight rather than severe (WHO).
const double bmiUnderweightMin = 17;

/// BMI from which a weight counts as normal (WHO).
const double bmiNormalMin = 18.5;

/// BMI from which a weight counts as overweight (WHO).
const double bmiOverweightMin = 25;

/// BMI from which a weight counts as obese (WHO).
const double bmiObeseMin = 30;

/// Fewest measurements on a weekday for the weekday pattern to show it.
const int minMeasurementsPerWeekday = 2;

/// Decimals of a trend relative to body weight: a few tenths of a percent.
const int trendPercentDecimals = 2;

/// Decimals of the measurements per week.
const int measurementFrequencyDecimals = 2;

/// Days with measurements from which the trend is shown.
const int trendFirstDays = 3;

/// Days after the last measurement for which the trend is continued.
const int trendMaxGapDays = 7;

/// Weekly change of the trend, as a fraction of body weight, below which it
/// counts as steady: 0.08 kg at 80 kg.
const double steadyWeeklyChange = 0.001;

/// Distance of a reading from the trend, as a fraction of body weight, from
/// which the daily sentence mentions it: 0.16 kg at 80 kg.
const double notableReadingDistance = 0.002;

/// Distance of a weight from the entry closest in time, as a fraction, from
/// which it is asked about.
const double typoDistance = 0.3;

/// Distance from that entry, as a fraction, within which a weight with a
/// shifted decimal point counts as the one that was meant.
const double typoMatchDistance = 0.15;

/// Weights in kg that a first entry is not asked about.
const ({double min, double max}) plausibleWeightKg = (min: 20, max: 400);

/// Most rows below the chart of Today.
const int maxTodayRows = 4;
