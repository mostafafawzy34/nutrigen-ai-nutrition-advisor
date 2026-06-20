import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'main_scaffold.dart';
import '../config.dart';
import 'user_prefs_helper.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Backend field name maps
//   Goal display label        → API string
//   Activity display label    → API string
//   Condition display label   → API disease_id
// ─────────────────────────────────────────────────────────────────────────────
const _goalMap = {
  'Lose Weight':    'lose_weight',
  'Maintain Weight':'maintain_weight',
  'Gain Weight':    'gain_weight',
  'Build Muscle':   'build_muscle',
};

const _activityMap = {
  'Sedentary':   'sedentary',   // desk job, no exercise
  'Light':       'light',       // 1-3 days/week
  'Moderate':    'moderate',    // 3-5 days/week
  'Active':      'active',      // 6-7 days/week
  'Very Active': 'very_active', // physical job + training
};

const _conditionMap = {
  'Type-2 Diabetes':   'diabetes',
  'Hypertension':      'hypertension',
  'Heart Disease':     'heart_disease',
  'Kidney Disease':    'kidney_disease',
  'High Cholesterol':  'high_cholesterol',
  'Obesity':           'obesity',
  'GERD / Acid Reflux':'gerd',
  'IBS':               'ibs',
  'Gout':              'gout',
  'Celiac / Gluten-Free':'celiac',
};

// ─────────────────────────────────────────────────────────────────────────────
class CompleteProfileScreen extends StatefulWidget {
  final bool isEditing;
  const CompleteProfileScreen({super.key, this.isEditing = false});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  // ── Core required fields ───────────────────────────────────────────────────
  final _ageCtrl    = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();

  String _gender   = '';
  String _activity = '';
  String _goal     = '';

  // ── Health conditions (multi-select) ──────────────────────────────────────
  final _conditions = Map<String, bool>.fromEntries(
    _conditionMap.keys.map((k) => MapEntry(k, false)),
  );

  // ── Optional: circumference measurements ──────────────────────────────────
  final _waistCtrl  = TextEditingController();
  final _neckCtrl   = TextEditingController();
  final _hipCtrl    = TextEditingController();

  // ── Optional: frame & shape measurements ──────────────────────────────────
  final _wristCtrl    = TextEditingController();
  final _shoulderCtrl = TextEditingController();
  final _forearmCtrl  = TextEditingController();
  final _thighCtrl    = TextEditingController();
  final _calfCtrl     = TextEditingController();

  bool _showCircumference = false;
  bool _showFrame         = false;


  @override
  void initState() {
    super.initState();
    if (widget.isEditing) _prefillFromPrefs();
  }

  Future<void> _prefillFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    const goalRev = {
      'lose_weight': 'Lose Weight', 'maintain_weight': 'Maintain Weight',
      'gain_weight': 'Gain Weight', 'build_muscle': 'Build Muscle',
    };
    const actRev = {
      'sedentary': 'Sedentary', 'light': 'Light', 'moderate': 'Moderate',
      'active': 'Active', 'very_active': 'Very Active',
    };
    setState(() {
      final age    = (prefs.getDouble('age')    ?? 0);
      final weight = (prefs.getDouble('weight') ?? 0);
      final height = (prefs.getDouble('height') ?? 0);
      if (age    > 0) _ageCtrl.text    = age.toStringAsFixed(0);
      if (weight > 0) _weightCtrl.text = weight.toStringAsFixed(0);
      if (height > 0) _heightCtrl.text = height.toStringAsFixed(0);
      final g = prefs.getString('gender') ?? '';
      if (g.isNotEmpty) {
        _gender = '${g[0].toUpperCase()}${g.substring(1)}';
      }
      _activity = actRev[prefs.getString('activityLevel') ?? ''] ?? '';
      _goal     = goalRev[prefs.getString('fitnessGoal')  ?? ''] ?? '';
      final saved = prefs.getStringList('diseaseIds') ?? [];
      final rev   = {for (final e in _conditionMap.entries) e.value: e.key};
      for (final id in saved) {
        final label = rev[id];
        if (label != null) _conditions[label] = true;
      }
    });
  }

  // ── Validation ─────────────────────────────────────────────────────────────
  String? _validate() {
    final age    = int.tryParse(_ageCtrl.text.trim());
    final weight = double.tryParse(_weightCtrl.text.trim());
    final height = double.tryParse(_heightCtrl.text.trim());

    if (age == null || age < 15 || age > 80)
      return 'Age must be between 15 and 80 years.';
    if (weight == null || weight < 30 || weight > 250)
      return 'Weight must be between 30 and 250 kg.';
    if (height == null || height < 120 || height > 230)
      return 'Height must be between 120 and 230 cm.';
    if (_gender.isEmpty)      return 'Please select a gender.';
    if (_activity.isEmpty)    return 'Please select an activity level.';
    if (_goal.isEmpty)        return 'Please select a goal.';

    // Optional circumference validation (only if user filled any of them)
    final waist    = double.tryParse(_waistCtrl.text.trim());
    final neck     = double.tryParse(_neckCtrl.text.trim());
    final hip      = double.tryParse(_hipCtrl.text.trim());

    if (_waistCtrl.text.isNotEmpty && (waist == null || waist < 40 || waist > 200))
      return 'Waist must be between 40 and 200 cm.';
    if (_neckCtrl.text.isNotEmpty && (neck == null || neck < 20 || neck > 80))
      return 'Neck must be between 20 and 80 cm.';
    if (_hipCtrl.text.isNotEmpty && (hip == null || hip < 50 || hip > 200))
      return 'Hip must be between 50 and 200 cm.';
    if (waist != null && neck != null && waist <= neck)
      return 'Waist must be larger than neck circumference.';

    // Optional frame validation
    final wrist    = double.tryParse(_wristCtrl.text.trim());
    final shoulder = double.tryParse(_shoulderCtrl.text.trim());

    if (_wristCtrl.text.isNotEmpty && (wrist == null || wrist < 10 || wrist > 40))
      return 'Wrist must be between 10 and 40 cm.';
    if (_shoulderCtrl.text.isNotEmpty && (shoulder == null || shoulder < 30 || shoulder > 80))
      return 'Shoulder must be between 30 and 80 cm.';

    return null; // all good
  }

  // ── Build API payload ──────────────────────────────────────────────────────
  Map<String, dynamic> _buildPayload() {
    final payload = <String, dynamic>{
      'age':            int.parse(_ageCtrl.text.trim()),
      'gender':         _gender.toLowerCase(),
      'weight':         double.parse(_weightCtrl.text.trim()),
      'height':         double.parse(_heightCtrl.text.trim()),
      'activity_level': _activityMap[_activity] ?? 'moderate',
      'fitness_goal':   _goalMap[_goal] ?? 'maintain_weight',
      'disease_ids':    _conditions.entries
          .where((e) => e.value)
          .map((e) => _conditionMap[e.key]!)
          .toList(),
    };

    // Only include optional fields if they have values
    void addOpt(String key, TextEditingController ctrl) {
      final v = ctrl.text.trim();
      if (v.isNotEmpty) payload[key] = double.parse(v);
    }

    addOpt('waist_cm',    _waistCtrl);
    addOpt('neck_cm',     _neckCtrl);
    addOpt('hip_cm',      _hipCtrl);
    addOpt('wrist_cm',    _wristCtrl);
    addOpt('shoulder_cm', _shoulderCtrl);
    addOpt('forearm_cm',  _forearmCtrl);
    addOpt('thigh_cm',    _thighCtrl);
    addOpt('calf_cm',     _calfCtrl);

    return payload;
  }

  // ── Save ──────────────────────────────────────────────────────────────────
  Future<void> _saveProfile() async {
    final error = _validate();
    if (error != null) {
      _showSnack(error, isError: true);
      return;
    }

    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) {
      _showSnack('Session not found. Please log in again.', isError: true);
      return;
    }

    _showLoading();

    try {
      final response = await http.patch(
        Uri.parse('${AppConfig.baseUrl}/update/$userId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(_buildPayload()),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;
      Navigator.pop(context); // close loading

      if (response.statusCode == 200) {
        final data        = jsonDecode(response.body);
        // The server returns the full updated user document.
        // Save everything to SharedPreferences via the shared helper
        // so home, progress and profile tabs all read correct data instantly.
        final updatedUser = data['user'] as Map<String, dynamic>?;
        if (updatedUser != null) {
          await saveUserToPrefs(prefs, updatedUser);
        }

        // Clear ALL local plan and intake data before navigating away.
        // This runs synchronously before pop so MealsTab ALWAYS starts clean.
        await prefs.remove('cachedMealPlan');
        await prefs.remove('cachedMealPlanDate');

        if (!mounted) return;
        if (widget.isEditing) {
          _showSnack('Profile updated! Go to Meals to generate your new plan.', isError: false);
          Navigator.pop(context, true);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainScaffold()),
          );
        }
      } else {
        final body = jsonDecode(response.body);
        _showSnack(body['error'] ?? body['message'] ?? 'Failed to save profile.',
            isError: true);
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showSnack('Connection error. Please check your network.', isError: true);
    }
  }

  void _showLoading() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: isDark ? Colors.white : Colors.black,
              ),
              const SizedBox(height: 24),
              Text(widget.isEditing ? 'Updating your profile…' : 'Customising your plan…',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── UI ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding:
            const EdgeInsets.symmetric(horizontal: 28.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────────────
            Text(widget.isEditing ? 'Edit Profile' : 'Complete Your Profile',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black)),
            const SizedBox(height: 6),
            Text(
              'Fill in your details to receive a personalised meal plan.\n'
              'Fields marked with * are required.',
              style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                  fontSize: 13),
            ),
            const SizedBox(height: 28),

            // ── Section: Basic Info ────────────────────────────────────────
            _sectionHeader('Basic Information', isDark),

            // Age
            _label('Age (years) *', isDark),
            _numField(
              controller: _ageCtrl,
              hint: 'e.g. 25',
              isDark: isDark,
              min: 15,
              max: 80,
              isDecimal: false,
            ),
            _hint('15 – 80 years', isDark),

            const SizedBox(height: 20),

            // Gender
            _label('Gender *', isDark),
            Row(
              children: ['Male', 'Female'].map((g) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _chip(g, _gender, (v) => setState(() => _gender = v),
                    isDark),
              )).toList(),
            ),

            const SizedBox(height: 20),

            // Weight + Height side by side
            Row(children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Weight (kg) *', isDark),
                  _numField(
                    controller: _weightCtrl,
                    hint: '70',
                    isDark: isDark,
                    min: 30,
                    max: 250,
                  ),
                  _hint('30 – 250 kg', isDark),
                ],
              )),
              const SizedBox(width: 16),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Height (cm) *', isDark),
                  _numField(
                    controller: _heightCtrl,
                    hint: '175',
                    isDark: isDark,
                    min: 120,
                    max: 230,
                  ),
                  _hint('120 – 230 cm', isDark),
                ],
              )),
            ]),

            const SizedBox(height: 28),

            // ── Section: Activity & Goal ───────────────────────────────────
            _sectionHeader('Activity & Goal', isDark),

            _label('Activity Level *', isDark),
            _hint(
              'Sedentary: desk job · Light: 1–3 days · Moderate: 3–5 days\n'
              'Active: 6–7 days · Very Active: physical job + training',
              isDark,
              topPad: 0,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _activityMap.keys
                  .map((a) => _chip(a, _activity,
                      (v) => setState(() => _activity = v), isDark))
                  .toList(),
            ),

            const SizedBox(height: 20),

            _label('Your Goal *', isDark),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _goalMap.keys
                  .map((g) => _chip(g, _goal,
                      (v) => setState(() => _goal = v), isDark))
                  .toList(),
            ),

            const SizedBox(height: 28),

            // ── Section: Health Conditions ─────────────────────────────────
            _sectionHeader('Health Conditions (Optional)', isDark),
            Text(
              'Select any conditions you have. Your meal plan will be '
              'medically filtered to stay within safe thresholds.',
              style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                  fontSize: 12),
            ),
            const SizedBox(height: 12),
            ..._conditions.keys.map((key) => _conditionTile(key, isDark)),

            const SizedBox(height: 28),

            // ── Section: Advanced Measurements ────────────────────────────
            _sectionHeader('Advanced Measurements (Optional)', isDark),
            Text(
              'Providing these measurements unlocks more accurate body '
              'composition analysis using the US Navy formula, frame size '
              'calculation, and body shape classification.',
              style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                  fontSize: 12),
            ),
            const SizedBox(height: 16),

            // ── Circumference sub-section ──────────────────────────────────
            _advancedToggle(
              icon: Icons.straighten,
              title: 'Circumference Measurements',
              subtitle: 'Unlocks US Navy BF%, waist-to-hip ratio, body shape',
              expanded: _showCircumference,
              onToggle: () =>
                  setState(() => _showCircumference = !_showCircumference),
              isDark: isDark,
            ),
            if (_showCircumference) ...[
              const SizedBox(height: 16),
              _infoBox(
                '📐  Measure at the widest point of each area, '
                'standing upright. Use a soft tape measure held snug but '
                'not tight. Measure in centimetres.',
                isDark,
              ),
              const SizedBox(height: 16),

              // Waist + Neck row
              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Waist (cm)', isDark),
                    _numField(
                      controller: _waistCtrl,
                      hint: '80',
                      isDark: isDark,
                      min: 40,
                      max: 200,
                    ),
                    _hint('40 – 200 cm', isDark),
                  ],
                )),
                const SizedBox(width: 16),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Neck (cm)', isDark),
                    _numField(
                      controller: _neckCtrl,
                      hint: '38',
                      isDark: isDark,
                      min: 20,
                      max: 80,
                    ),
                    _hint('20 – 80 cm', isDark),
                  ],
                )),
              ]),

              const SizedBox(height: 16),

              // Hip (only for body shape / WHR)
              _label('Hip (cm)', isDark),
              _numField(
                controller: _hipCtrl,
                hint: '95',
                isDark: isDark,
                min: 50,
                max: 200,
              ),
              _hint('50 – 200 cm  ·  Required for waist-to-hip ratio', isDark),
              const SizedBox(height: 16),
            ],

            // ── Frame & Shape sub-section ──────────────────────────────────
            _advancedToggle(
              icon: Icons.accessibility_new,
              title: 'Frame & Shape Measurements',
              subtitle: 'Unlocks frame size, ideal weight, V-shape classification',
              expanded: _showFrame,
              onToggle: () => setState(() => _showFrame = !_showFrame),
              isDark: isDark,
            ),
            if (_showFrame) ...[
              const SizedBox(height: 16),
              _infoBox(
                '📏  Wrist: measure at the narrowest point just below the '
                'wrist bone.\n'
                'Shoulder: measure across the widest point of the shoulders.\n'
                'Forearm, Thigh, Calf: measure at the fullest point.',
                isDark,
              ),
              const SizedBox(height: 16),

              // Wrist + Shoulder row
              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Wrist (cm)', isDark),
                    _numField(
                      controller: _wristCtrl,
                      hint: '17',
                      isDark: isDark,
                      min: 10,
                      max: 40,
                    ),
                    _hint('10 – 40 cm', isDark),
                  ],
                )),
                const SizedBox(width: 16),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Shoulder (cm)', isDark),
                    _numField(
                      controller: _shoulderCtrl,
                      hint: '45',
                      isDark: isDark,
                      min: 30,
                      max: 80,
                    ),
                    _hint('30 – 80 cm', isDark),
                  ],
                )),
              ]),

              const SizedBox(height: 16),

              // Forearm + Thigh row
              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Forearm (cm)', isDark),
                    _numField(
                      controller: _forearmCtrl,
                      hint: '28',
                      isDark: isDark,
                      min: 15,
                      max: 60,
                    ),
                    _hint('15 – 60 cm', isDark),
                  ],
                )),
                const SizedBox(width: 16),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Thigh (cm)', isDark),
                    _numField(
                      controller: _thighCtrl,
                      hint: '55',
                      isDark: isDark,
                      min: 20,
                      max: 100,
                    ),
                    _hint('20 – 100 cm', isDark),
                  ],
                )),
              ]),

              const SizedBox(height: 16),

              // Calf
              _label('Calf (cm)', isDark),
              _numField(
                controller: _calfCtrl,
                hint: '37',
                isDark: isDark,
                min: 15,
                max: 70,
              ),
              _hint('15 – 70 cm', isDark),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 36),

            // ── Save button ───────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isDark ? Colors.white : Colors.black,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Text(
                  widget.isEditing ? 'Save Changes' : 'Save & Generate My Plan',
                  style: TextStyle(
                      color: isDark ? Colors.black : Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  // ── Shared widget builders ────────────────────────────────────────────────

  Widget _sectionHeader(String title, bool isDark) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(children: [
          Expanded(
            child: Divider(
                color: isDark ? Colors.white12 : Colors.grey.shade200),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: isDark ? Colors.white38 : Colors.grey.shade500),
            ),
          ),
          Expanded(
            child: Divider(
                color: isDark ? Colors.white12 : Colors.grey.shade200),
          ),
        ]),
      );

  Widget _label(String text, bool isDark) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black)),
      );

  Widget _hint(String text, bool isDark, {double topPad = 4}) => Padding(
        padding: EdgeInsets.only(top: topPad, bottom: 4),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white38 : Colors.grey.shade500)),
      );

  /// Number input with optional range enforcement via inputFormatters
  Widget _numField({
    required TextEditingController controller,
    required String hint,
    required bool isDark,
    required double min,
    required double max,
    bool isDecimal = true,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isDecimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      inputFormatters: [
        isDecimal
            ? FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))
            : FilteringTextInputFormatter.digitsOnly,
      ],
      style: TextStyle(
          color: isDark ? Colors.white : Colors.black, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
            color: isDark ? Colors.white30 : Colors.grey.shade400,
            fontSize: 14),
        filled: true,
        fillColor: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.grey.shade50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
              color: isDark ? Colors.white12 : Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
              color: isDark ? const Color(0xFF90A955) : Colors.black,
              width: 1.5),
        ),
      ),
    );
  }

  /// Selectable pill chip
  Widget _chip(String title, String current, Function(String) onTap,
      bool isDark) {
    final selected = title == current;
    return GestureDetector(
      onTap: () => onTap(title),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? Colors.white : Colors.black)
              : (isDark ? Colors.white.withOpacity(0.06) : Colors.white),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: selected
                  ? (isDark ? Colors.white : Colors.black)
                  : (isDark
                      ? Colors.white12
                      : Colors.grey.shade300)),
        ),
        child: Text(title,
            style: TextStyle(
                color: selected
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white70 : Colors.black87),
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      ),
    );
  }

  Widget _conditionTile(String key, bool isDark) {
    final checked = _conditions[key] ?? false;
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      visualDensity: VisualDensity.compact,
      title: Text(key,
          style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white70 : Colors.black87)),
      value: checked,
      activeColor: const Color(0xFF90A955),
      checkColor: Colors.white,
      onChanged: (v) => setState(() => _conditions[key] = v!),
    );
  }

  /// Expandable toggle card for advanced measurement groups
  Widget _advancedToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool expanded,
    required VoidCallback onToggle,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: expanded
              ? (isDark
                  ? const Color(0xFF90A955).withOpacity(0.12)
                  : const Color(0xFF90A955).withOpacity(0.07))
              : (isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.grey.shade50),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: expanded
                ? const Color(0xFF90A955).withOpacity(0.4)
                : (isDark ? Colors.white12 : Colors.grey.shade200),
          ),
        ),
        child: Row(children: [
          Icon(icon,
              size: 20,
              color: expanded
                  ? const Color(0xFF90A955)
                  : (isDark ? Colors.white38 : Colors.grey)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? Colors.white38
                            : Colors.grey.shade500)),
              ],
            ),
          ),
          Icon(
            expanded ? Icons.expand_less : Icons.expand_more,
            color: isDark ? Colors.white38 : Colors.grey,
          ),
        ]),
      ),
    );
  }

  Widget _infoBox(String text, bool isDark) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.04)
              : Colors.blue.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isDark ? Colors.white12 : Colors.blue.shade100),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: isDark ? Colors.white54 : Colors.blue.shade800)),
      );

  @override
  void dispose() {
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _waistCtrl.dispose();
    _neckCtrl.dispose();
    _hipCtrl.dispose();
    _wristCtrl.dispose();
    _shoulderCtrl.dispose();
    _forearmCtrl.dispose();
    _thighCtrl.dispose();
    _calfCtrl.dispose();
    super.dispose();
  }
}