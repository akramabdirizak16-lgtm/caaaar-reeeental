import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'models.dart';

const _ink = Color(0xFF16352E);
const _mint = Color(0xFFDCF4EB);
const _muted = Color(0xFF718079);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _isRegister = false;
  bool _showPassword = false;
  bool _rememberMe = true;
  bool _busy = false;
  String? _formError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _formError = null;
    });
    final state = context.read<AppState>();
    if (_isRegister) {
      String? error;
      try {
        error = await state.register(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
        );
      } catch (exception) {
        error = exception.toString();
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error == null) {
          _isRegister = state.currentUser == null;
          _password.clear();
          _confirm.clear();
        } else {
          _formError = error;
        }
      });
      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Account created. Check your email if confirmation is required.',
            ),
          ),
        );
      }
      return;
    }

    String? error;
    try {
      await state.login(
        email: _email.text,
        password: _password.text,
        rememberMe: _rememberMe,
      );
    } catch (exception) {
      error = exception.toString();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _formError = error;
    });
  }

  Future<void> _showForgotPassword() async {
    final emailController = TextEditingController(text: _email.text);
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset your password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'We’ll send a secure password reset link to your email address.',
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Account email'),
                keyboardType: TextInputType.emailAddress,
                validator: _emailValidator,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              String? error;
              try {
                error = await context.read<AppState>().resetPassword(
                  email: emailController.text,
                );
              } catch (exception) {
                error = exception.toString();
              }
              if (!dialogContext.mounted || !mounted) return;
              if (error != null) {
                ScaffoldMessenger.of(dialogContext)
                    .showSnackBar(SnackBar(content: Text(error)));
              } else {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Send reset link'),
          ),
        ],
      ),
    );
    emailController.dispose();
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('If the account exists, a reset link has been sent.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isWide = MediaQuery.sizeOf(context).width > 900;
    final form = _authForm(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Padding(
              padding: EdgeInsets.all(isWide ? 28 : 18),
              child: isWide
                  ? Row(
                      children: [
                        Expanded(child: _authHero(context)),
                        const SizedBox(width: 34),
                        SizedBox(width: 430, child: form),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _authBrand(),
                          const SizedBox(height: 30),
                          form,
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
      floatingActionButton: isWide
          ? FloatingActionButton.small(
              tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
              onPressed: () => context.read<AppState>().toggleDarkMode(),
              child: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            )
          : null,
    );
  }

  Widget _authHero(BuildContext context) => Container(
    height: double.infinity,
    padding: const EdgeInsets.all(48),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(32),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF153D34), Color(0xFF24745E), Color(0xFF102C27)],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -25,
          bottom: 10,
          child: Icon(
            Icons.directions_car_filled_rounded,
            size: 300,
            color: Colors.white.withValues(alpha: .1),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _authBrand(light: true),
            const Spacer(),
            const Text(
              'Make every\njourney count.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 54,
                height: 1.07,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.5,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'One calm place to manage your fleet, customers, and bookings.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: .76),
                fontSize: 16,
                height: 1.6,
              ),
            ),
            const Spacer(),
            Row(
              children: [
                _heroMetric('Fleet', 'At a glance'),
                const SizedBox(width: 32),
                _heroMetric('Bookings', 'Under control'),
                const SizedBox(width: 32),
                _heroMetric('Local', 'Private by design'),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  Widget _heroMetric(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: TextStyle(
          color: Colors.white.withValues(alpha: .65),
          fontSize: 12,
        ),
      ),
    ],
  );

  Widget _authBrand({bool light = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: light ? Colors.white.withValues(alpha: .15) : _mint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          Icons.near_me_rounded,
          color: light ? Colors.white : const Color(0xFF176B58),
        ),
      ),
      const SizedBox(width: 12),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NORTHSTAR',
            style: TextStyle(
              color: light ? Colors.white : _ink,
              fontSize: 14,
              letterSpacing: 1.8,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'RENTALS',
            style: TextStyle(
              color: light ? Colors.white70 : _muted,
              fontSize: 10,
              letterSpacing: 2.4,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _authForm(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (MediaQuery.sizeOf(context).width > 900) _authBrand(),
        if (MediaQuery.sizeOf(context).width > 900) const SizedBox(height: 54),
        Text(
          _isRegister ? 'Create your account' : 'Welcome back',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isRegister
              ? 'Set up your local rentals workspace in a minute.'
              : 'Sign in to pick up where you left off.',
          style: const TextStyle(color: _muted, height: 1.5),
        ),
        const SizedBox(height: 28),
        if (_isRegister) ...[
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline),
            ),
            textCapitalization: TextCapitalization.words,
            validator: (value) => value == null || value.trim().length < 2
                ? 'Enter your full name.'
                : null,
          ),
          const SizedBox(height: 14),
        ],
        TextFormField(
          controller: _email,
          decoration: const InputDecoration(
            labelText: 'Email address',
            prefixIcon: Icon(Icons.mail_outline),
          ),
          keyboardType: TextInputType.emailAddress,
          validator: _emailValidator,
        ),
        if (_isRegister) ...[
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            keyboardType: TextInputType.phone,
            validator: (value) => value == null || value.trim().length < 7
                ? 'Enter a valid phone number.'
                : null,
          ),
        ],
        const SizedBox(height: 14),
        TextFormField(
          controller: _password,
          obscureText: !_showPassword,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              tooltip: _showPassword ? 'Hide password' : 'Show password',
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword ? Icons.visibility_off : Icons.visibility,
              ),
            ),
          ),
          validator: (value) => value == null || value.length < 6
              ? 'Use at least 6 characters.'
              : null,
        ),
        if (_isRegister) ...[
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirm,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Confirm password',
              prefixIcon: Icon(Icons.lock_outline),
            ),
            validator: (value) =>
                value != _password.text ? 'Passwords do not match.' : null,
          ),
        ],
        if (!_isRegister) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Checkbox(
                value: _rememberMe,
                onChanged: (value) =>
                    setState(() => _rememberMe = value ?? false),
              ),
              const Text('Remember me'),
              const Spacer(),
              TextButton(
                onPressed: _showForgotPassword,
                child: const Text('Forgot password?'),
              ),
            ],
          ),
        ],
        if (_formError != null) ...[
          const SizedBox(height: 8),
          Text(
            _formError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 14),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isRegister ? 'Create account' : 'Sign in'),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _isRegister ? 'Already have an account? ' : 'New to Northstar? ',
              style: const TextStyle(color: _muted),
            ),
            TextButton(
              onPressed: () => setState(() {
                _isRegister = !_isRegister;
                _formError = null;
              }),
              child: Text(_isRegister ? 'Sign in' : 'Create account'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Your data stays on this device.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    ),
  );
}

String? _emailValidator(String? value) {
  if (value == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
    return 'Enter a valid email address.';
  }
  return null;
}

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key});

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AppState>().updatePassword(_password.text);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Password updated.')));
      }
    } catch (exception) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = exception.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Choose a new password',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Your password will be securely updated in Supabase.',
                    style: TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                    ),
                    validator: (value) => value == null || value.length < 6
                        ? 'Use at least 6 characters.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirm,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                    ),
                    validator: (value) => value != _password.text
                        ? 'Passwords do not match.'
                        : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Update password'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class RentalWorkspace extends StatefulWidget {
  const RentalWorkspace({super.key});

  @override
  State<RentalWorkspace> createState() => _RentalWorkspaceState();
}

class _RentalWorkspaceState extends State<RentalWorkspace> {
  int _selected = 0;
  static const _pages = [
    'Overview',
    'Fleet',
    'Explore',
    'Bookings',
    'Customers',
  ];
  static const _icons = [
    Icons.grid_view_rounded,
    Icons.directions_car_filled_outlined,
    Icons.explore_outlined,
    Icons.calendar_month_outlined,
    Icons.people_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1000;
    final user = context.watch<AppState>().currentUser!;
    final appState = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: isWide
            ? null
            : Text(
                _pages[_selected],
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
        actions: [
          IconButton(
            tooltip: 'Shopping cart',
            onPressed: () => showCartDialog(context),
            icon: Badge(
              isLabelVisible: appState.cart.isNotEmpty,
              label: Text('${appState.cart.length}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(width: 8),
          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: _mint,
                    child: Text(
                      user.name.isEmpty ? 'N' : user.name[0].toUpperCase(),
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    user.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: () => _openSettings(context),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
              ),
            )
          else
            PopupMenuButton<String>(
              tooltip: 'Account settings',
              onSelected: (value) {
                if (value == 'settings') _openSettings(context);
                if (value == 'logout') context.read<AppState>().logout();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'settings', child: Text('Settings')),
                PopupMenuItem(value: 'logout', child: Text('Sign out')),
              ],
              child: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: _mint,
                  child: Text(
                    user.name.isEmpty ? 'N' : user.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 8, 18),
              child: _SideNavigation(
                selected: _selected,
                onSelect: (index) => setState(() => _selected = index),
                onSettings: () => _openSettings(context),
              ),
            ),
          Expanded(child: _pageForIndex(_selected)),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selected,
              onDestinationSelected: (index) =>
                  setState(() => _selected = index),
              destinations: List.generate(
                _pages.length,
                (index) => NavigationDestination(
                  icon: Icon(_icons[index]),
                  label: _pages[index],
                ),
              ),
            ),
    );
  }

  Widget _pageForIndex(int index) => switch (index) {
    0 => DashboardScreen(
      onNavigate: (page) => setState(() => _selected = page),
    ),
    1 => const FleetScreen(),
    2 => const CatalogScreen(),
    3 => const BookingsScreen(),
    _ => const CustomersScreen(),
  };

  Future<void> _openSettings(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => const SettingsDialog(),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.selected,
    required this.onSelect,
    required this.onSettings,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onSettings;

  static const pages = [
    'Overview',
    'Fleet',
    'Explore',
    'Bookings',
    'Customers',
  ];
  static const icons = [
    Icons.grid_view_rounded,
    Icons.directions_car_filled_outlined,
    Icons.explore_outlined,
    Icons.calendar_month_outlined,
    Icons.people_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) => Container(
    width: 235,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 32),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.near_me_rounded,
                  color: Color(0xFF176B58),
                ),
              ),
              const SizedBox(width: 11),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NORTHSTAR',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    'RENTALS',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        for (var index = 0; index < pages.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              selected: selected == index,
              selectedTileColor: const Color(0xFFE6F4EE),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Icon(icons[index], size: 21),
              title: Text(
                pages[index],
                style: TextStyle(
                  color: selected == index ? const Color(0xFF176B58) : null,
                  fontWeight: selected == index
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              onTap: () => onSelect(index),
            ),
          ),
        const Spacer(),
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: const Icon(Icons.settings_outlined, size: 21),
          title: const Text('Settings'),
          onTap: onSettings,
        ),
      ],
    ),
  );
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final now = DateTime.now();
    final rentalsThisMonth = state.bookings
        .where(
          (booking) =>
              booking.createdAt.year == now.year &&
              booking.createdAt.month == now.month &&
              booking.status != 'Cancelled',
        )
        .length;
    final today = DateTime(now.year, now.month, now.day);
    final rentedCarIds = state.bookings
        .where(
          (booking) =>
              booking.status == 'Confirmed' &&
              !booking.pickupDate.isAfter(today) &&
              booking.returnDate.isAfter(today),
        )
        .map((booking) => booking.carId)
        .toSet();
    final rentedCars = rentedCarIds.length;
    final available = state.cars
        .where((car) => car.isAvailable && !rentedCarIds.contains(car.id))
        .length;
    final totalRevenue = state.bookings
        .where(
          (booking) =>
              booking.status == 'Confirmed' || booking.status == 'Completed',
        )
        .fold<double>(0, (total, booking) => total + booking.totalPrice);
    final customers = {
      for (final customer in state.customers) customer.email,
      for (final booking in state.bookings) booking.customerEmail,
    }.length;
    final stats = [
      _StatData(
        'Total cars',
        '${state.cars.length}',
        Icons.directions_car_outlined,
        const Color(0xFF176B58),
        '+2 this month',
      ),
      _StatData(
        'Available',
        '$available',
        Icons.check_circle_outline,
        const Color(0xFF438B66),
        'Ready to rent',
      ),
      _StatData(
        'Rented cars',
        '$rentedCars',
        Icons.key_outlined,
        const Color(0xFFCB8A3C),
        'Active rentals',
      ),
      _StatData(
        'Customers',
        '$customers',
        Icons.people_outline,
        const Color(0xFF6674B7),
        'Customer records',
      ),
      _StatData(
        'Bookings',
        '${state.bookings.length}',
        Icons.calendar_month_outlined,
        const Color(0xFFB36B8C),
        '$rentalsThisMonth this month',
      ),
      _StatData(
        'Revenue',
        _money(totalRevenue),
        Icons.payments_outlined,
        const Color(0xFF2D8193),
        'Confirmed & completed',
      ),
    ];
    final width = MediaQuery.sizeOf(context).width;
    final columns = width > 1450
        ? 3
        : width > 680
        ? 2
        : 1;
    final bookingCounts = <String, int>{};
    for (final booking in state.bookings.where(
      (b) => b.status != 'Cancelled',
    )) {
      bookingCounts.update(
        booking.carId,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    final popular = state.cars.toList()
      ..sort(
        (a, b) =>
            (bookingCounts[b.id] ?? 0).compareTo(bookingCounts[a.id] ?? 0),
      );
    return ListView(
      padding: EdgeInsets.fromLTRB(
        width > 1000 ? 34 : 18,
        16,
        width > 1000 ? 34 : 18,
        32,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _greeting(state.currentUser?.name ?? 'there'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Here’s what’s happening with your rentals today.',
                    style: TextStyle(color: _muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        LayoutBuilder(
          builder: (context, constraints) {
            final gap = 14.0;
            final cardWidth =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: stats
                  .map(
                    (item) => SizedBox(
                      width: cardWidth,
                      child: _StatCard(data: item),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 18),
        _QuickActions(onNavigate: onNavigate),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 860) {
              return Column(
                children: [
                  _RevenueCard(bookings: state.bookings),
                  const SizedBox(height: 18),
                  _ActivityCard(activities: state.activities),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _RevenueCard(bookings: state.bookings),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 2,
                  child: _ActivityCard(activities: state.activities),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 860) {
              return Column(
                children: [
                  _RecentBookings(bookings: state.bookings),
                  const SizedBox(height: 18),
                  _PopularCars(cars: popular.take(4).toList()),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _RecentBookings(bookings: state.bookings),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 2,
                  child: _PopularCars(cars: popular.take(4).toList()),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return '$greeting, ${name.split(' ').first}';
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: Text(
              'Quick actions',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => showCarForm(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add a car'),
          ),
          OutlinedButton.icon(
            onPressed: context.read<AppState>().cars.isEmpty
                ? null
                : () => showBookingForm(context),
            icon: const Icon(Icons.calendar_month_outlined, size: 18),
            label: const Text('New booking'),
          ),
          OutlinedButton.icon(
            onPressed: () => onNavigate(2),
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: const Text('Browse cars'),
          ),
          OutlinedButton.icon(
            onPressed: () => onNavigate(4),
            icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
            label: const Text('Customers'),
          ),
        ],
      ),
    ),
  );
}

class _StatData {
  const _StatData(this.label, this.value, this.icon, this.color, this.note);
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String note;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});
  final _StatData data;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: data.color.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(data.icon, color: data.color),
              ),
              const Spacer(),
              const Icon(Icons.more_horiz, color: _muted),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            data.value,
            style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Text(
            data.label,
            style: const TextStyle(color: _muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Text(
            data.note,
            style: TextStyle(
              color: data.color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.bookings});
  final List<RentalBooking> bookings;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final values = List<double>.generate(6, (index) {
      final month = DateTime(now.year, now.month - 5 + index);
      return bookings
          .where(
            (booking) =>
                (booking.status == 'Confirmed' ||
                    booking.status == 'Completed') &&
                booking.createdAt.year == month.year &&
                booking.createdAt.month == month.month,
          )
          .fold<double>(0, (total, booking) => total + booking.totalPrice);
    });
    final maxValue = math.max(1.0, values.reduce(math.max));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Revenue overview',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Rental revenue over the last six months',
                        style: TextStyle(color: _muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '6 months',
                    style: TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(6, (index) {
                  final month = DateTime(now.year, now.month - 5 + index);
                  final isCurrent =
                      month.year == now.year && month.month == now.month;
                  final barHeight = math.max(
                    8.0,
                    115 * values[index] / maxValue,
                  );
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (values[index] > 0)
                            Text(
                              _compactMoney(values[index]),
                              style: const TextStyle(
                                fontSize: 10,
                                color: _muted,
                              ),
                            ),
                          const SizedBox(height: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            height: barHeight,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: isCurrent
                                  ? const Color(0xFF176B58)
                                  : const Color(0xFFB7DCCD),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _monthName(month.month),
                            style: TextStyle(
                              fontSize: 11,
                              color: isCurrent
                                  ? const Color(0xFF176B58)
                                  : _muted,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activities});
  final List<String> activities;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent activity',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          const Text(
            'A live log of changes in your workspace',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (activities.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 23),
              child: _EmptyState(
                icon: Icons.bolt_outlined,
                title: 'No activity yet',
                subtitle: 'Updates will show here as you use the app.',
              ),
            )
          else
            for (final activity in activities.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: _mint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        size: 17,
                        color: Color(0xFF176B58),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        activity,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    ),
  );
}

class _RecentBookings extends StatelessWidget {
  const _RecentBookings({required this.bookings});
  final List<RentalBooking> bookings;

  @override
  Widget build(BuildContext context) {
    final recent = bookings.take(4).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent bookings',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (recent.isEmpty)
              const _EmptyState(
                icon: Icons.calendar_month_outlined,
                title: 'No bookings yet',
                subtitle: 'Bookings will appear here.',
              )
            else
              for (final booking in recent)
                Builder(
                  builder: (context) {
                    final car = context.read<AppState>().carById(booking.carId);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          _AvatarTile(
                            image: _firstImage(car),
                            icon: Icons.directions_car_filled_outlined,
                            size: 43,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  booking.customerName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${car?.brand ?? 'Car'} ${car?.model ?? ''} · ${_formatDate(booking.pickupDate)}',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _money(booking.totalPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _StatusPill(status: booking.status),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}

class _PopularCars extends StatelessWidget {
  const _PopularCars({required this.cars});
  final List<RentalCar> cars;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Popular cars',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          const Text(
            'Your fleet at a glance',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (cars.isEmpty)
            const _EmptyState(
              icon: Icons.directions_car_outlined,
              title: 'No cars yet',
              subtitle: 'Add a car to get started.',
            )
          else
            for (final car in cars)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    _AvatarTile(
                      image: _firstImage(car),
                      icon: Icons.directions_car_filled,
                      size: 42,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${car.brand} ${car.name}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${car.seats} seats · ${car.transmission}',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${_money(car.pricePerDay)}/d',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    ),
  );
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({required this.image, required this.icon, this.size = 48});
  final String? image;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: Container(
      width: size,
      height: size,
      color: const Color(0xFFEAF2EE),
      child: image == null
          ? Icon(icon, color: const Color(0xFF487361))
          : _CarImage(image: image!, fit: BoxFit.cover),
    ),
  );
}

class FleetScreen extends StatefulWidget {
  const FleetScreen({super.key});

  @override
  State<FleetScreen> createState() => _FleetScreenState();
}

class _FleetScreenState extends State<FleetScreen> {
  final _search = TextEditingController();
  String _availability = 'All cars';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = _search.text.trim().toLowerCase();
    final cars = state.cars.where((car) {
      final matchesText =
          query.isEmpty ||
          '${car.name} ${car.brand} ${car.model} ${car.registrationNumber}'
              .toLowerCase()
              .contains(query);
      final matchesAvailability =
          _availability == 'All cars' ||
          (_availability == 'Available' && car.isAvailable) ||
          (_availability == 'Unavailable' && !car.isAvailable);
      return matchesText && matchesAvailability;
    }).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
      children: [
        _PageHeading(
          title: 'Your fleet',
          subtitle:
              '${state.cars.length} vehicles · manage your rental inventory',
          action: FilledButton.icon(
            onPressed: () => showCarForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Add a car'),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: math.min(MediaQuery.sizeOf(context).width - 48, 390),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search name, brand, plate...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            SizedBox(
              width: 175,
              child: DropdownButtonFormField<String>(
                initialValue: _availability,
                decoration: const InputDecoration(labelText: 'Availability'),
                items: const ['All cars', 'Available', 'Unavailable']
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _availability = value ?? 'All cars'),
              ),
            ),
            Text(
              '${cars.length} results',
              style: const TextStyle(color: _muted),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (cars.isEmpty)
          const _EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matching cars',
            subtitle: 'Try adjusting your search or availability filter.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 1300
                  ? 3
                  : constraints.maxWidth > 760
                  ? 2
                  : 1;
              final gap = 16.0;
              final tileWidth =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: cars
                    .map(
                      (car) => SizedBox(
                        width: tileWidth,
                        child: _FleetCarCard(
                          car: car,
                          onEdit: () => showCarForm(context, car: car),
                          onDetails: () => showCarDetails(context, car),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

class _FleetCarCard extends StatelessWidget {
  const _FleetCarCard({
    required this.car,
    required this.onEdit,
    required this.onDetails,
  });
  final RentalCar car;
  final VoidCallback onEdit;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              _CarImage(image: _firstImage(car), height: 184),
              Positioned(
                top: 13,
                left: 13,
                child: _StatusPill(
                  status: car.isAvailable ? 'Available' : 'Unavailable',
                ),
              ),
              Positioned(
                top: 5,
                right: 5,
                child: PopupMenuButton<String>(
                  tooltip: 'Car actions',
                  onSelected: (value) async {
                    if (value == 'edit') {
                      onEdit();
                      return;
                    }
                    if (value == 'details') {
                      onDetails();
                      return;
                    }
                    if (value == 'availability') {
                      await state.setCarAvailability(car.id, !car.isAvailable);
                      return;
                    }
                    if (value == 'delete') {
                      final confirmed = await _confirm(
                        context,
                        'Remove ${car.name}?',
                        'This car will be removed from your fleet.',
                      );
                      if (confirmed != true || !context.mounted) return;
                      try {
                        await context.read<AppState>().deleteCar(car.id);
                      } on StateError catch (error) {
                        if (context.mounted) {
                          _showMessage(context, error.message);
                        }
                      }
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'details',
                      child: Text('View details'),
                    ),
                    const PopupMenuItem(value: 'edit', child: Text('Edit car')),
                    PopupMenuItem(
                      value: 'availability',
                      child: Text(
                        car.isAvailable ? 'Mark unavailable' : 'Mark available',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete car'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 15, 17, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${car.brand} ${car.name}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    Text(
                      _money(car.pricePerDay),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF176B58),
                      ),
                    ),
                    const Text(
                      '/day',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '${car.model} · ${car.year} · ${car.registrationNumber}',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    _FeatureText(
                      icon: Icons.local_gas_station_outlined,
                      text: car.fuelType,
                    ),
                    const SizedBox(width: 14),
                    _FeatureText(
                      icon: Icons.settings_outlined,
                      text: car.transmission,
                    ),
                    const SizedBox(width: 14),
                    _FeatureText(
                      icon: Icons.event_seat_outlined,
                      text: '${car.seats} seats',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  String _fuel = 'All fuel types';
  String _sort = 'Recommended';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pickup = DateTime.now().add(const Duration(days: 1));
    final dropoff = pickup.add(const Duration(days: 3));
    final search = _search.text.trim().toLowerCase();
    final cars = state.cars.where((car) {
      return car.isAvailable &&
          state.isCarAvailable(car.id, pickup, dropoff) &&
          (_fuel == 'All fuel types' || car.fuelType == _fuel) &&
          (search.isEmpty ||
              '${car.brand} ${car.model} ${car.name}'.toLowerCase().contains(
                search,
              ));
    }).toList();
    if (_sort == 'Price: low to high') {
      cars.sort((a, b) => a.pricePerDay.compareTo(b.pricePerDay));
    } else if (_sort == 'Price: high to low') {
      cars.sort((a, b) => b.pricePerDay.compareTo(a.pricePerDay));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
      children: [
        _PageHeading(
          title: 'Find your next ride',
          subtitle:
              'Explore the fleet and reserve a car for your next journey.',
          action: OutlinedButton.icon(
            onPressed: () => showCartDialog(context),
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text('Cart (${state.cart.length})'),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: math.min(MediaQuery.sizeOf(context).width - 48, 360),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search cars',
                ),
              ),
            ),
            SizedBox(
              width: 175,
              child: DropdownButtonFormField<String>(
                initialValue: _fuel,
                decoration: const InputDecoration(labelText: 'Fuel'),
                items:
                    const [
                          'All fuel types',
                          'Petrol',
                          'Hybrid',
                          'Electric',
                          'Diesel',
                        ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => _fuel = value ?? 'All fuel types'),
              ),
            ),
            SizedBox(
              width: 195,
              child: DropdownButtonFormField<String>(
                initialValue: _sort,
                decoration: const InputDecoration(labelText: 'Sort by'),
                items:
                    const [
                          'Recommended',
                          'Price: low to high',
                          'Price: high to low',
                        ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => _sort = value ?? 'Recommended'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (cars.isEmpty)
          const _EmptyState(
            icon: Icons.directions_car_outlined,
            title: 'No cars available for these dates',
            subtitle: 'Try another search or check back later.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 1300
                  ? 3
                  : constraints.maxWidth > 760
                  ? 2
                  : 1;
              final gap = 16.0;
              final cardWidth =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: cars
                    .map(
                      (car) => SizedBox(
                        width: cardWidth,
                        child: _CatalogCarCard(
                          car: car,
                          inCart: state.cart.any(
                            (item) => item.carId == car.id,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

class _CatalogCarCard extends StatelessWidget {
  const _CatalogCarCard({required this.car, required this.inCart});
  final RentalCar car;
  final bool inCart;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            _CarImage(image: _firstImage(car), height: 185),
            const Positioned(
              top: 13,
              left: 13,
              child: _StatusPill(status: 'Available'),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Material(
                color: Colors.white.withValues(alpha: .92),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'View car details',
                  onPressed: () => showCarDetails(context, car),
                  icon: const Icon(
                    Icons.open_in_new_rounded,
                    size: 19,
                    color: _ink,
                  ),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 16, 17, 17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${car.brand} ${car.name}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Text(
                    _money(car.pricePerDay),
                    style: const TextStyle(
                      color: Color(0xFF176B58),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const Text(
                    '/day',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                car.model,
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _FeatureText(
                    icon: Icons.local_gas_station_outlined,
                    text: car.fuelType,
                  ),
                  _FeatureText(
                    icon: Icons.settings_outlined,
                    text: car.transmission,
                  ),
                  _FeatureText(
                    icon: Icons.event_seat_outlined,
                    text: '${car.seats} seats',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => showCarDetails(context, car),
                      child: const Text('View details'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: inCart
                          ? () => showCartDialog(context)
                          : () {
                              context.read<AppState>().addToCart(car.id);
                              _showMessage(
                                context,
                                '${car.brand} ${car.name} added to cart.',
                              );
                            },
                      icon: Icon(
                        inCart ? Icons.check : Icons.add_shopping_cart,
                        size: 18,
                      ),
                      label: Text(inCart ? 'In cart' : 'Add to cart'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<void> showCarForm(BuildContext context, {RentalCar? car}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _CarFormDialog(car: car),
  );
}

class _CarFormDialog extends StatefulWidget {
  const _CarFormDialog({this.car});
  final RentalCar? car;

  @override
  State<_CarFormDialog> createState() => _CarFormDialogState();
}

class _CarFormDialogState extends State<_CarFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _brand;
  late final TextEditingController _model;
  late final TextEditingController _year;
  late final TextEditingController _registration;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _seats;
  late final TextEditingController _color;
  late List<String> _images;
  String _fuel = 'Petrol';
  String _transmission = 'Automatic';
  bool _available = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final car = widget.car;
    _name = TextEditingController(text: car?.name ?? '');
    _brand = TextEditingController(text: car?.brand ?? '');
    _model = TextEditingController(text: car?.model ?? '');
    _year = TextEditingController(text: '${car?.year ?? DateTime.now().year}');
    _registration = TextEditingController(text: car?.registrationNumber ?? '');
    _price = TextEditingController(
      text: car == null ? '' : '${car.pricePerDay}',
    );
    _description = TextEditingController(text: car?.description ?? '');
    _seats = TextEditingController(text: '${car?.seats ?? 5}');
    _color = TextEditingController(text: car?.color ?? '');
    _images = List<String>.from(car?.images ?? const []);
    _fuel = car?.fuelType ?? 'Petrol';
    _transmission = car?.transmission ?? 'Automatic';
    _available = car?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _model.dispose();
    _year.dispose();
    _registration.dispose();
    _price.dispose();
    _description.dispose();
    _seats.dispose();
    _color.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final images = await ImagePicker().pickMultiImage(imageQuality: 78);
      if (images.isEmpty || !mounted) return;
      final encoded = <String>[];
      for (final image in images) {
        encoded.add(base64Encode(await image.readAsBytes()));
      }
      if (mounted) setState(() => _images = [..._images, ...encoded]);
    } catch (error) {
      if (mounted) {
        _showMessage(context, 'Could not open the image gallery: $error');
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final car = RentalCar(
      id: widget.car?.id ?? 'car-${DateTime.now().microsecondsSinceEpoch}',
      name: _name.text.trim(),
      brand: _brand.text.trim(),
      model: _model.text.trim(),
      year: int.parse(_year.text),
      registrationNumber: _registration.text.trim(),
      pricePerDay: double.parse(_price.text),
      description: _description.text.trim(),
      fuelType: _fuel,
      transmission: _transmission,
      seats: int.parse(_seats.text),
      color: _color.text.trim(),
      images: _images,
      isAvailable: _available,
    );
    try {
      await context.read<AppState>().saveCar(car);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _showMessage(context, 'Could not save this car: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.car == null ? 'Add a car' : 'Edit ${widget.car!.name}'),
    content: SizedBox(
      width: 650,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _dialogField(_name, 'Car name', validator: _required),
                  _dialogField(_brand, 'Brand', validator: _required),
                  _dialogField(_model, 'Model', validator: _required),
                  _dialogField(
                    _year,
                    'Year',
                    keyboard: TextInputType.number,
                    validator: _yearValidator,
                  ),
                  _dialogField(
                    _registration,
                    'Registration number',
                    validator: _required,
                  ),
                  _dialogField(
                    _price,
                    'Price per day',
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: _priceValidator,
                  ),
                  _dialogField(
                    _seats,
                    'Number of seats',
                    keyboard: TextInputType.number,
                    validator: _seatValidator,
                  ),
                  _dialogField(_color, 'Color', validator: _required),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: 195,
                    child: DropdownButtonFormField<String>(
                      initialValue: _fuel,
                      decoration: const InputDecoration(labelText: 'Fuel type'),
                      items: const ['Petrol', 'Diesel', 'Hybrid', 'Electric']
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _fuel = value ?? 'Petrol'),
                    ),
                  ),
                  SizedBox(
                    width: 195,
                    child: DropdownButtonFormField<String>(
                      initialValue: _transmission,
                      decoration: const InputDecoration(
                        labelText: 'Transmission',
                      ),
                      items: const ['Automatic', 'Manual']
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _transmission = value ?? 'Automatic'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
                validator: _required,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _available,
                onChanged: (value) => setState(() => _available = value),
                title: const Text('Available for rental'),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Car photos',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pickImages,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Choose from device'),
                  ),
                ],
              ),
              if (_images.isNotEmpty)
                SizedBox(
                  height: 82,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _images.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _CarImage(
                            image: _images[index],
                            width: 95,
                            height: 78,
                          ),
                        ),
                        Positioned(
                          top: 1,
                          right: 1,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _images.removeAt(index)),
                            child: const CircleAvatar(
                              radius: 11,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const Text(
                  'No photos selected. You can add them later.',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(widget.car == null ? 'Add car' : 'Save changes'),
      ),
    ],
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required.' : null;

String? _yearValidator(String? value) {
  final year = int.tryParse(value ?? '');
  if (year == null || year < 1900 || year > DateTime.now().year + 1) {
    return 'Enter a valid year.';
  }
  return null;
}

String? _priceValidator(String? value) {
  final price = double.tryParse(value ?? '');
  if (price == null || price <= 0) return 'Enter a price above zero.';
  return null;
}

String? _seatValidator(String? value) {
  final seats = int.tryParse(value ?? '');
  if (seats == null || seats < 1 || seats > 20) return 'Enter 1–20 seats.';
  return null;
}

Widget _dialogField(
  TextEditingController controller,
  String label, {
  TextInputType? keyboard,
  String? Function(String?)? validator,
}) => SizedBox(
  width: 195,
  child: TextFormField(
    controller: controller,
    keyboardType: keyboard,
    decoration: InputDecoration(labelText: label),
    validator: validator,
  ),
);

Future<void> showCarDetails(BuildContext context, RentalCar car) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      contentPadding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      content: SizedBox(
        width: 590,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CarImage(image: _firstImage(car), height: 240),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${car.brand} ${car.name}',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        _StatusPill(
                          status: car.isAvailable ? 'Available' : 'Unavailable',
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${car.model} · ${car.year}',
                      style: const TextStyle(color: _muted),
                    ),
                    const SizedBox(height: 17),
                    Text(car.description, style: const TextStyle(height: 1.5)),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 20,
                      runSpacing: 12,
                      children: [
                        _FeatureText(
                          icon: Icons.local_gas_station_outlined,
                          text: car.fuelType,
                        ),
                        _FeatureText(
                          icon: Icons.settings_outlined,
                          text: car.transmission,
                        ),
                        _FeatureText(
                          icon: Icons.event_seat_outlined,
                          text: '${car.seats} seats',
                        ),
                        _FeatureText(
                          icon: Icons.palette_outlined,
                          text: car.color,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_money(car.pricePerDay)} / day',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF176B58),
                            ),
                          ),
                        ),
                        FilledButton(
                          onPressed: car.isAvailable
                              ? () {
                                  context.read<AppState>().addToCart(car.id);
                                  Navigator.pop(dialogContext);
                                  showCartDialog(context);
                                }
                              : null,
                          child: const Text('Add to cart'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _search = TextEditingController();
  String _status = 'All bookings';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = _search.text.trim().toLowerCase();
    final bookings = state.bookings.where((booking) {
      final car = state.carById(booking.carId);
      final matchesText =
          '${booking.id} ${booking.customerName} ${booking.customerEmail} ${car?.brand ?? ''} ${car?.name ?? ''}'
              .toLowerCase()
              .contains(query);
      return matchesText &&
          (_status == 'All bookings' || booking.status == _status);
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
      children: [
        _PageHeading(
          title: 'Bookings',
          subtitle:
              '${state.bookings.length} reservations · search and manage rentals',
          action: FilledButton.icon(
            onPressed: state.cars.isEmpty
                ? null
                : () => showBookingForm(context),
            icon: const Icon(Icons.add),
            label: const Text('New booking'),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: math.min(MediaQuery.sizeOf(context).width - 48, 390),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search name, booking ID, car...',
                ),
              ),
            ),
            SizedBox(
              width: 185,
              child: DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Booking status'),
                items:
                    const [
                          'All bookings',
                          'Pending',
                          'Confirmed',
                          'Completed',
                          'Cancelled',
                        ]
                        .map(
                          (item) =>
                              DropdownMenuItem(value: item, child: Text(item)),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => _status = value ?? 'All bookings'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (bookings.isEmpty)
          const _EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'No bookings found',
            subtitle: 'Create a booking or change your filters.',
          )
        else
          for (final booking in bookings)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _BookingCard(
                booking: booking,
                onDetails: () => showBookingDetails(context, booking),
                onEdit: () => showBookingForm(context, booking: booking),
              ),
            ),
      ],
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.onDetails,
    required this.onEdit,
  });
  final RentalBooking booking;
  final VoidCallback onDetails;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final car = context.read<AppState>().carById(booking.carId);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onDetails,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 620;
              final details = Row(
                children: [
                  _AvatarTile(
                    image: _firstImage(car),
                    icon: Icons.directions_car_outlined,
                    size: 54,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.customerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${car?.brand ?? 'Car'} ${car?.name ?? ''} · ${booking.id}',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_formatDate(booking.pickupDate)} – ${_formatDate(booking.returnDate)} · ${booking.rentalDays} days',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              );
              final actions = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _money(booking.totalPrice),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 5),
                      _StatusPill(status: booking.status),
                    ],
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Booking actions',
                    onSelected: (value) async {
                      if (value == 'edit') onEdit();
                      if (value == 'details') onDetails();
                      if (value == 'cancel') {
                        final confirmed = await _confirm(
                          context,
                          'Cancel this booking?',
                          'Booking ${booking.id} will be marked as cancelled.',
                        );
                        if (confirmed == true && context.mounted) {
                          await context.read<AppState>().cancelBooking(
                            booking.id,
                          );
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'details',
                        child: Text('View details'),
                      ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit booking'),
                      ),
                      if (booking.status != 'Cancelled' &&
                          booking.status != 'Completed')
                        const PopupMenuItem(
                          value: 'cancel',
                          child: Text('Cancel booking'),
                        ),
                    ],
                  ),
                ],
              );
              if (compact) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: details),
                        actions,
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: details),
                  actions,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

Future<void> showBookingForm(
  BuildContext context, {
  RentalBooking? booking,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _BookingFormDialog(booking: booking),
  );
}

class _BookingFormDialog extends StatefulWidget {
  const _BookingFormDialog({this.booking});
  final RentalBooking? booking;

  @override
  State<_BookingFormDialog> createState() => _BookingFormDialogState();
}

class _BookingFormDialogState extends State<_BookingFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late String _carId;
  late DateTime _pickup;
  late DateTime _returnDate;
  String _status = 'Confirmed';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().currentUser!;
    final booking = widget.booking;
    _name = TextEditingController(text: booking?.customerName ?? user.name);
    _email = TextEditingController(text: booking?.customerEmail ?? user.email);
    _phone = TextEditingController(text: booking?.customerPhone ?? user.phone);
    final cars = context.read<AppState>().cars;
    _carId = booking?.carId ?? cars.first.id;
    _pickup =
        booking?.pickupDate ??
        _dateOnly(DateTime.now().add(const Duration(days: 1)));
    _returnDate = booking?.returnDate ?? _pickup.add(const Duration(days: 3));
    _status = booking?.status ?? 'Confirmed';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _selectDate({required bool pickup}) async {
    final current = pickup ? _pickup : _returnDate;
    final first = pickup
        ? _dateOnly(DateTime.now())
        : _pickup.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: current.isBefore(first) ? first : current,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    setState(() {
      if (pickup) {
        _pickup = _dateOnly(date);
        if (!_returnDate.isAfter(_pickup)) {
          _returnDate = _pickup.add(const Duration(days: 1));
        }
      } else {
        _returnDate = _dateOnly(date);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await context.read<AppState>().createBooking(
      bookingId: widget.booking?.id,
      customerName: _name.text,
      customerEmail: _email.text,
      customerPhone: _phone.text,
      carId: _carId,
      pickup: _pickup,
      returnDate: _returnDate,
      status: _status,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final car = state.carById(_carId);
    final days = _returnDate.difference(_pickup).inDays;
    return AlertDialog(
      title: Text(widget.booking == null ? 'Create booking' : 'Edit booking'),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Customer name'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(
                    labelText: 'Customer email',
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: _emailValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  keyboardType: TextInputType.phone,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _carId,
                  decoration: const InputDecoration(labelText: 'Rental car'),
                  items: state.cars
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text(
                            '${item.brand} ${item.name} · ${_money(item.pricePerDay)}/day',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _carId = value ?? _carId),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _DateButton(
                        label: 'Pickup',
                        date: _pickup,
                        onTap: () => _selectDate(pickup: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DateButton(
                        label: 'Return',
                        date: _returnDate,
                        onTap: () => _selectDate(pickup: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items:
                      const ['Pending', 'Confirmed', 'Completed', 'Cancelled']
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                  onChanged: (value) =>
                      setState(() => _status = value ?? 'Confirmed'),
                ),
                if (car != null && days > 0) ...[
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$days day${days == 1 ? '' : 's'} · ${_money(car.pricePerDay * days)} total',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF176B58),
                      ),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  widget.booking == null ? 'Create booking' : 'Save changes',
                ),
        ),
      ],
    );
  }
}

Future<void> showBookingDetails(
  BuildContext context,
  RentalBooking booking,
) async {
  final car = context.read<AppState>().carById(booking.carId);
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Booking details'),
      content: SizedBox(
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.id,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                _StatusPill(status: booking.status),
              ],
            ),
            const Divider(height: 26),
            _DetailLine(label: 'Customer', value: booking.customerName),
            _DetailLine(label: 'Email', value: booking.customerEmail),
            _DetailLine(label: 'Phone', value: booking.customerPhone),
            _DetailLine(
              label: 'Car',
              value: '${car?.brand ?? ''} ${car?.model ?? 'Removed car'}',
            ),
            _DetailLine(
              label: 'Pickup',
              value: _formatDate(booking.pickupDate),
            ),
            _DetailLine(
              label: 'Return',
              value: _formatDate(booking.returnDate),
            ),
            _DetailLine(
              label: 'Rental duration',
              value: '${booking.rentalDays} days',
            ),
            _DetailLine(
              label: 'Total amount',
              value: _money(booking.totalPrice),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
        if (booking.status != 'Cancelled' && booking.status != 'Completed')
          FilledButton.tonal(
            onPressed: () async {
              await context.read<AppState>().cancelBooking(booking.id);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Cancel booking'),
          ),
      ],
    ),
  );
}

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final customers = <String, _CustomerRecord>{};
    for (final customer in state.customers) {
      customers[customer.email] = _CustomerRecord(
        name: customer.name,
        email: customer.email,
        phone: customer.phone,
        bookings: 0,
        spent: 0,
      );
    }
    for (final booking in state.bookings) {
      final existing = customers[booking.customerEmail];
      customers[booking.customerEmail] = _CustomerRecord(
        name: booking.customerName,
        email: booking.customerEmail,
        phone: booking.customerPhone,
        bookings: (existing?.bookings ?? 0) + 1,
        spent:
            (existing?.spent ?? 0) +
            (booking.status == 'Confirmed' || booking.status == 'Completed'
                ? booking.totalPrice
                : 0),
      );
    }
    final query = _search.text.trim().toLowerCase();
    final records =
        customers.values
            .where(
              (item) => '${item.name} ${item.email} ${item.phone}'
                  .toLowerCase()
                  .contains(query),
            )
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
      children: [
        _PageHeading(
          title: 'Customers',
          subtitle: '${customers.length} customer records',
          action: OutlinedButton.icon(
            onPressed: () => showCustomerForm(context),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Add customer'),
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: math.min(MediaQuery.sizeOf(context).width - 48, 390),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search customers',
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (records.isEmpty)
          const _EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No customers found',
            subtitle: 'Customer records are added when accounts or bookings are created.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 1250
                  ? 3
                  : constraints.maxWidth > 760
                  ? 2
                  : 1;
              final gap = 14.0;
              final cardWidth =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: records
                    .map(
                      (customer) => SizedBox(
                        width: cardWidth,
                        child: _CustomerCard(customer: customer),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

class _CustomerRecord {
  const _CustomerRecord({
    required this.name,
    required this.email,
    required this.phone,
    required this.bookings,
    required this.spent,
  });
  final String name;
  final String email;
  final String phone;
  final int bookings;
  final double spent;
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.customer});
  final _CustomerRecord customer;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: _mint,
                foregroundColor: _ink,
                child: Text(
                  customer.name.isEmpty ? '?' : customer.name[0].toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  customer.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Customer actions',
                onSelected: (value) {
                  if (value == 'contact') {
                    showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(customer.name),
                        content: SelectableText(
                          '${customer.email}\n${customer.phone}',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                  }
                  if (value == 'history') {
                    final items = context
                        .read<AppState>()
                        .bookings
                        .where(
                          (booking) => booking.customerEmail == customer.email,
                        )
                        .toList();
                    showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text('${customer.name} · booking history'),
                        content: SizedBox(
                          width: 430,
                          child: items.isEmpty
                              ? const Text('No bookings yet.')
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: items
                                      .map(
                                        (booking) => ListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title: Text(booking.id),
                                          subtitle: Text(
                                            '${_formatDate(booking.pickupDate)} · ${booking.status}',
                                          ),
                                          trailing: Text(
                                            _money(booking.totalPrice),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'contact',
                    child: Text('Contact details'),
                  ),
                  PopupMenuItem(
                    value: 'history',
                    child: Text('Booking history'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(customer.email, style: const TextStyle(color: _muted)),
          const SizedBox(height: 5),
          Text(customer.phone, style: const TextStyle(color: _muted)),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: _CustomerMetric(
                  label: 'Bookings',
                  value: '${customer.bookings}',
                ),
              ),
              Expanded(
                child: _CustomerMetric(
                  label: 'Total spent',
                  value: _money(customer.spent),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _CustomerMetric extends StatelessWidget {
  const _CustomerMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
      ),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
    ],
  );
}

Future<void> showCustomerForm(BuildContext context) async {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Add customer'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: _emailValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phone,
                decoration: const InputDecoration(labelText: 'Phone'),
                keyboardType: TextInputType.phone,
                validator: _required,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              await context.read<AppState>().saveCustomer(
                name: name.text,
                email: email.text,
                phone: phone.text,
              );
            } catch (error) {
              if (!dialogContext.mounted || !context.mounted) return;
              ScaffoldMessenger.of(dialogContext)
                  .showSnackBar(SnackBar(content: Text('$error')));
              return;
            }
            if (!dialogContext.mounted || !context.mounted) return;
            Navigator.pop(dialogContext, true);
          },
          child: const Text('Create customer'),
        ),
      ],
    ),
  );
  name.dispose();
  email.dispose();
  phone.dispose();
  if (result == true && context.mounted) {
    _showMessage(context, 'Customer saved to the cloud.');
  }
}

Future<void> showCartDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (context) => const _CartDialog(),
  );
}

class _CartDialog extends StatefulWidget {
  const _CartDialog();

  @override
  State<_CartDialog> createState() => _CartDialogState();
}

class _CartDialogState extends State<_CartDialog> {
  bool _checkingOut = false;

  Future<void> _selectDate(CartRental item, {required bool pickup}) async {
    final current = pickup ? item.pickupDate : item.returnDate;
    final first = pickup
        ? _dateOnly(DateTime.now())
        : item.pickupDate.add(const Duration(days: 1));
    final selected = await showDatePicker(
      context: context,
      initialDate: current.isBefore(first) ? first : current,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (selected == null || !mounted) return;
    final state = context.read<AppState>();
    var newPickup = item.pickupDate;
    var newReturn = item.returnDate;
    if (pickup) {
      newPickup = _dateOnly(selected);
      if (!newReturn.isAfter(newPickup)) {
        newReturn = newPickup.add(const Duration(days: 1));
      }
    } else {
      newReturn = _dateOnly(selected);
    }
    state.updateCartDates(item.carId, pickup: newPickup, returnDate: newReturn);
  }

  Future<void> _checkout() async {
    final state = context.read<AppState>();
    for (final item in state.cart) {
      if (item.rentalDays < 1 ||
          !state.isCarAvailable(item.carId, item.pickupDate, item.returnDate)) {
        _showMessage(
          context,
          'One or more cars are unavailable for the selected dates.',
        );
        return;
      }
    }
    final confirmed = await _confirm(
      context,
      'Confirm your booking?',
      'This will create ${state.cart.length} confirmed booking${state.cart.length == 1 ? '' : 's'} for ${_money(state.cart.fold<double>(0, (total, item) => total + state.cartTotalFor(item)))}.',
      confirmLabel: 'Confirm booking',
    );
    if (confirmed != true || !mounted) return;
    setState(() => _checkingOut = true);
    try {
      await state.checkoutCart();
      if (!mounted) return;
      Navigator.pop(context);
      _showMessage(
        context,
        'Your booking${state.bookings.length == 1 ? '' : 's'} confirmed.',
      );
    } on StateError catch (error) {
      if (mounted) {
        setState(() => _checkingOut = false);
        _showMessage(context, error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _checkingOut = false);
        _showMessage(context, 'Could not complete the booking: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cart = state.cart;
    final total = cart.fold<double>(
      0,
      (sum, item) => sum + state.cartTotalFor(item),
    );
    return AlertDialog(
      title: Row(
        children: [
          const Expanded(child: Text('Your cart')),
          if (cart.isNotEmpty)
            Text(
              '${cart.length} item${cart.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
        ],
      ),
      content: SizedBox(
        width: 650,
        child: cart.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: _EmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Your cart is empty',
                  subtitle: 'Add a car from Explore to get started.',
                ),
              )
            : SizedBox(
                height: math.min(MediaQuery.sizeOf(context).height * .58, 510),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        itemCount: cart.length,
                        separatorBuilder: (_, _) => const Divider(height: 22),
                        itemBuilder: (context, index) {
                          final item = cart[index];
                          final car = state.carById(item.carId);
                          if (car == null) return const SizedBox.shrink();
                          final available = state.isCarAvailable(
                            item.carId,
                            item.pickupDate,
                            item.returnDate,
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _AvatarTile(
                                    image: _firstImage(car),
                                    icon: Icons.directions_car_outlined,
                                    size: 58,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${car.brand} ${car.name}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${_money(car.pricePerDay)} per day',
                                          style: const TextStyle(
                                            color: _muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    _money(state.cartTotalFor(item)),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove from cart',
                                    onPressed: () =>
                                        state.removeFromCart(item.carId),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  _DateButton(
                                    label: 'Pickup',
                                    date: item.pickupDate,
                                    onTap: () =>
                                        _selectDate(item, pickup: true),
                                  ),
                                  _DateButton(
                                    label: 'Return',
                                    date: item.returnDate,
                                    onTap: () =>
                                        _selectDate(item, pickup: false),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    child: Text(
                                      '${item.rentalDays} day${item.rentalDays == 1 ? '' : 's'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (!available)
                                const Padding(
                                  padding: EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Unavailable for these dates. Adjust the dates or remove this car.',
                                    style: TextStyle(
                                      color: Color(0xFFB34343),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const Divider(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Expanded(child: Text('Subtotal')),
                          Text(_money(total)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total amount',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            _money(total),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _checkingOut ? null : () => Navigator.pop(context),
          child: const Text('Continue browsing'),
        ),
        if (cart.isNotEmpty)
          FilledButton(
            onPressed: _checkingOut ? null : _checkout,
            child: _checkingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text('Book · ${_money(total)}'),
          ),
      ],
    );
  }
}

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser!;
    return AlertDialog(
      title: const Text('Settings'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: _mint,
                foregroundColor: _ink,
                child: Text(
                  user.name.isEmpty ? 'N' : user.name[0].toUpperCase(),
                ),
              ),
              title: Text(
                user.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('${user.email}\n${user.phone}'),
              isThreeLine: true,
            ),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: state.isDarkMode,
              onChanged: (_) => state.toggleDarkMode(),
              title: const Text('Dark appearance'),
              subtitle: const Text('Saved on this device'),
              secondary: const Icon(Icons.dark_mode_outlined),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.storage_outlined),
              title: Text('Supabase cloud storage'),
              subtitle: Text(
                'Fleet, customer, and booking records are stored in your cloud project.',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            Navigator.pop(context);
            await context.read<AppState>().logout();
          },
          child: const Text('Sign out'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({
    required this.title,
    required this.subtitle,
    this.action,
  });
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.7),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: _muted)),
      ],
    );
    if (MediaQuery.sizeOf(context).width <= 520) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: heading),
        ?action,
      ],
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.date,
    required this.onTap,
  });
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: const Icon(Icons.calendar_today_outlined, size: 16),
    label: Text('$label · ${_formatDate(date)}'),
  );
}

class _FeatureText extends StatelessWidget {
  const _FeatureText({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: _muted),
      const SizedBox(width: 5),
      Text(text, style: const TextStyle(color: _muted, fontSize: 12)),
    ],
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Available' || 'Confirmed' || 'Completed' => const Color(0xFF287B58),
      'Pending' => const Color(0xFFB67724),
      'Cancelled' || 'Unavailable' => const Color(0xFF9B5353),
      _ => _muted,
    };
    final background = switch (status) {
      'Available' || 'Confirmed' || 'Completed' => const Color(0xFFE5F4EB),
      'Pending' => const Color(0xFFFFF2DF),
      'Cancelled' || 'Unavailable' => const Color(0xFFF9E8E8),
      _ => const Color(0xFFEDF0EF),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 38, color: const Color(0xFF87A197)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 13),
          ),
        ],
      ),
    ),
  );
}

class _CarImage extends StatelessWidget {
  const _CarImage({
    this.image,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
  });
  final String? image;
  final double? height;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      height: height,
      width: width,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE8F1ED), Color(0xFFDCE9E3)],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.directions_car_filled_rounded,
          size: 54,
          color: Color(0xFF7FA08E),
        ),
      ),
    );
    if (image == null || image!.isEmpty) return placeholder();
    if (image!.startsWith('asset:')) {
      return Image.asset(
        image!.substring('asset:'.length),
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder(),
      );
    }
    if (image!.startsWith('https://') || image!.startsWith('http://')) {
      return Image.network(
        image!,
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder(),
        frameBuilder: (context, child, frame, _) =>
            frame == null ? placeholder() : child,
      );
    }
    try {
      final bytes = base64Decode(image!);
      return Image.memory(
        Uint8List.fromList(bytes),
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder(),
        frameBuilder: (context, child, frame, _) =>
            frame == null ? placeholder() : child,
      );
    } on FormatException {
      return placeholder();
    }
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 125,
          child: Text(label, style: const TextStyle(color: _muted)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

Future<bool?> _confirm(
  BuildContext context,
  String title,
  String message, {
  String confirmLabel = 'Confirm',
}) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: Text(message),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Keep'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text(confirmLabel),
      ),
    ],
  ),
);

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _money(num value) => '\$${value.toStringAsFixed(2)}';

String _compactMoney(num value) => value >= 1000
    ? '\$${(value / 1000).toStringAsFixed(1)}k'
    : '\$${value.toStringAsFixed(0)}';

String _formatDate(DateTime date) =>
    '${_monthName(date.month)} ${date.day}, ${date.year}';

String? _firstImage(RentalCar? car) {
  if (car == null || car.images.isEmpty) return null;
  return car.images.first;
}

String _monthName(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];
