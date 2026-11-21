import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  int? _errorStatusCode;

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _passwordController = TextEditingController();

  int _selectedSkillLevel = SkillLevelInfo.beginner;
  List<Spot> _availableSpots = [];
  String? _selectedHomeSpotId;

  @override
  void initState() {
    super.initState();
    _loadSpotsForRegistration();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadSpotsForRegistration() async {
    try {
      final spots = await ApiService().getSpots();
      if (mounted) {
        setState(() => _availableSpots = spots);
      }
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _errorStatusCode = null;
    });

    try {
      if (_isLogin) {
        await ApiService().login(
          _usernameController.text.trim(),
          _passwordController.text,
        );
      } else {
        await ApiService().register(
          email: _emailController.text.trim(),
          username: _usernameController.text.trim(),
          password: _passwordController.text,
          fullName: _fullNameController.text.trim(),
          skillLevel: _selectedSkillLevel,
          homeSpotId: _selectedHomeSpotId,
        );
      }

      await AppState().onAuthSuccess();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _errorStatusCode = e.statusCode;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _errorStatusCode = null;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _attemptExternalSignIn(String provider) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _errorStatusCode = null;
    });

    try {
      await ApiService().externalLogin(
        provider: provider,
        idToken: 'client-$provider-oauth-attempt',
      );
      await AppState().onAuthSuccess();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _errorStatusCode = e.statusCode;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _enterDemoMode() async {
    setState(() => _isLoading = true);
    await AppState().enterDemoMode();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final emailCtrl = TextEditingController();
    final tokenCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    bool showResetStep = false;
    bool busy = false;
    String? dialogStatus;
    bool isDialogError = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.lock_reset, color: PwrZoneColors.primaryCyan),
                SizedBox(width: 8),
                Expanded(child: Text('Възстановяване на парола')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Въведете вашия имейл адрес за изпращане на код за нулиране.',
                    style: TextStyle(fontSize: 13, color: PwrZoneColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Имейл адрес',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  if (showResetStep) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: tokenCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Токен за нулиране',
                        prefixIcon: Icon(Icons.key_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: newPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Нова парола',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                  ],
                  if (dialogStatus != null) ...[
                    const SizedBox(height: 12),
                    StatusBanner(
                      message: dialogStatus!,
                      color: isDialogError
                          ? PwrZoneColors.errorRose
                          : PwrZoneColors.verifiedEmerald,
                      icon: isDialogError
                          ? Icons.error_outline
                          : Icons.check_circle_outline,
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        setDialogState(() => showResetStep = !showResetStep),
                    child: Text(
                      showResetStep
                          ? 'Скрий полетата за код'
                          : 'Имам код за нулиране',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Затвори'),
              ),
              ElevatedButton(
                onPressed: busy
                    ? null
                    : () async {
                        final email = emailCtrl.text.trim();
                        if (!email.contains('@')) {
                          setDialogState(() {
                            dialogStatus = 'Въведете валиден имейл.';
                            isDialogError = true;
                          });
                          return;
                        }
                        setDialogState(() {
                          busy = true;
                          dialogStatus = null;
                        });
                        try {
                          if (!showResetStep) {
                            final msg = await ApiService().forgotPassword(email);
                            setDialogState(() {
                              dialogStatus = msg;
                              isDialogError = false;
                            });
                          } else {
                            await ApiService().resetPassword(
                              email: email,
                              token: tokenCtrl.text.trim(),
                              newPassword: newPassCtrl.text,
                            );
                            setDialogState(() {
                              dialogStatus = 'Паролата е обновена успешно.';
                              isDialogError = false;
                            });
                          }
                        } catch (e) {
                          setDialogState(() {
                            dialogStatus = e.toString();
                            isDialogError = true;
                          });
                        } finally {
                          setDialogState(() => busy = false);
                        }
                      },
                child: Text(showResetStep ? 'Смени парола' : 'Изпрати'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildErrorBanner() {
    if (_errorMessage == null) return const SizedBox.shrink();

    Color accent = PwrZoneColors.errorRose;
    IconData icon = Icons.error_outline;
    String prefix = '';

    if (_errorStatusCode == 423) {
      accent = PwrZoneColors.errorRose;
      icon = Icons.lock_clock;
      prefix = 'Заключен акаунт (423): ';
    } else if (_errorStatusCode == 429) {
      accent = PwrZoneColors.clubGold;
      icon = Icons.speed;
      prefix = 'Ограничение на заявките (429): ';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: StatusBanner(
        message: '$prefix$_errorMessage',
        color: accent,
        icon: icon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              PwrZoneColors.scaffoldBg,
              Color(0xFF06162E),
              PwrZoneColors.scaffoldBg,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: PwrCard(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: PwrZoneBrandMark(fontSize: 24)),
                        const SizedBox(height: 10),
                        Text(
                          _isLogin
                              ? 'Добре дошли обратно на вода'
                              : 'Създаване на кайт профил',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: PwrZoneColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildErrorBanner(),
                        if (!_isLogin) ...[
                          TextFormField(
                            controller: _fullNameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Име и фамилия',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Въведете име и фамилия'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Имейл адрес',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (v) => (v != null && v.contains('@'))
                                ? null
                                : 'Въведете валиден имейл',
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _usernameController,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: _isLogin
                                ? 'Потребителско име или Имейл'
                                : 'Потребителско име',
                            prefixIcon: const Icon(Icons.alternate_email),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Полето е задължително';
                            }
                            if (!_isLogin && v.trim().length < 3) {
                              return 'Минимум 3 символа';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _isLoading ? null : _submit(),
                          decoration: InputDecoration(
                            labelText: 'Парола',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Покажи паролата'
                                  : 'Скрий паролата',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6)
                              ? 'Паролата трябва да е поне 6 символа'
                              : null,
                        ),
                        if (_isLogin) ...[
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _showForgotPasswordDialog,
                              child: const Text('Забравена парола?'),
                            ),
                          ),
                        ],
                        if (!_isLogin) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Ниво на каране',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: PwrZoneColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: SkillLevelInfo.labels.entries.map((entry) {
                              final selected =
                                  _selectedSkillLevel == entry.key;
                              return ChoiceChip(
                                label: Text(entry.value),
                                selected: selected,
                                onSelected: (_) => setState(
                                  () => _selectedSkillLevel = entry.key,
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String?>(
                            initialValue: _selectedHomeSpotId,
                            decoration: const InputDecoration(
                              labelText: 'Домашен спот (по избор)',
                              prefixIcon: Icon(Icons.place_outlined),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Без избран спот'),
                              ),
                              ..._availableSpots.map(
                                (s) => DropdownMenuItem<String?>(
                                  value: s.id,
                                  child: Text('${s.name} (${s.country})'),
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setState(() => _selectedHomeSpotId = val),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: PwrZoneColors.scaffoldBg,
                                    ),
                                  )
                                : Text(_isLogin ? 'Вход' : 'Регистрация'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Expanded(child: Divider()),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'или продължи с',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: PwrZoneColors.textSubtle,
                                ),
                              ),
                            ),
                            Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : () => _attemptExternalSignIn('google'),
                                icon: const Icon(Icons.g_mobiledata, size: 22),
                                label: const Text('Google'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : () => _attemptExternalSignIn('apple'),
                                icon: const Icon(Icons.apple, size: 20),
                                label: const Text('Apple'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => setState(() {
                            _isLogin = !_isLogin;
                            _errorMessage = null;
                            _errorStatusCode = null;
                          }),
                          child: Text(
                            _isLogin
                                ? 'Нямате профил? Регистрирайте се'
                                : 'Вече имате профил? Влезте тук',
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _isLoading ? null : _enterDemoMode,
                          icon: const Icon(
                            Icons.explore_outlined,
                            size: 16,
                            color: PwrZoneColors.textMuted,
                          ),
                          label: const Text(
                            'Офлайн демо преглед',
                            style: TextStyle(
                              fontSize: 12,
                              color: PwrZoneColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
