import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tenant_provider.dart';
import '../models/tenant.dart';

class AddTenantScreen extends StatefulWidget {
  final Tenant? tenant;

  AddTenantScreen({this.tenant});

  @override
  _AddTenantScreenState createState() => _AddTenantScreenState();
}

class _AddTenantScreenState extends State<AddTenantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _roomController = TextEditingController();
  final _rentController = TextEditingController();
  DateTime _moveInDate = DateTime.now();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.tenant != null) {
      _populateFields();
    }
  }

  void _populateFields() {
    final tenant = widget.tenant!;
    _nameController.text = tenant.name;
    _phoneController.text = tenant.phone;
    _emailController.text = tenant.email;
    _roomController.text = tenant.roomNumber;
    _rentController.text = tenant.baseRent.toString();
    _moveInDate = tenant.moveInDate;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tenant == null ? 'Add Tenant' : 'Edit Tenant'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Personal Information',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name *',
                        prefixIcon: Icon(Icons.person),
                        hintText: 'Enter tenant\'s full name',
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter tenant name';
                        }
                        if (value.trim().length < 2) {
                          return 'Name must be at least 2 characters';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      decoration: InputDecoration(
                        labelText: 'Phone Number *',
                        prefixIcon: Icon(Icons.phone),
                        hintText: 'Enter 10-digit phone number',
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter phone number';
                        }
                        if (value.length != 10) {
                          return 'Please enter valid 10-digit phone number';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),
                    // TextFormField(
                    //   controller: _emailController,
                    //   decoration: InputDecoration(
                    //     labelText: 'Email Address *',
                    //     prefixIcon: Icon(Icons.email),
                    //     hintText: 'Enter email address',
                    //   ),
                    //   keyboardType: TextInputType.emailAddress,
                    //   validator: (value) {
                    //     if (value == null || value.isEmpty) {
                    //       return 'Please enter email address';
                    //     }
                    //     if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                    //       return 'Please enter valid email address';
                    //     }
                    //     return null;
                    //   },
                    // ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Property & Rent Details',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _roomController,
                      decoration: InputDecoration(
                        labelText: 'Room Number *',
                        prefixIcon: Icon(Icons.door_front_door),
                        hintText: 'e.g., 101, A-1, etc.',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter room number';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _rentController,
                      decoration: InputDecoration(
                        labelText: 'Monthly Rent *',
                        prefixIcon: Icon(Icons.currency_rupee),
                        prefixText: '₹ ',
                        hintText: 'Enter monthly rent amount',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter rent amount';
                        }
                        if (double.tryParse(value) == null) {
                          return 'Please enter valid amount';
                        }
                        if (double.parse(value) <= 0) {
                          return 'Rent amount must be greater than 0';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),
                    InkWell(
                      onTap: _selectDate,
                      child: Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, color: Theme.of(context).primaryColor),
                            SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Move-in Date',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${_moveInDate.day}/${_moveInDate.month}/${_moveInDate.year}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveTenant,
              child: _isLoading
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text('Saving...'),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(widget.tenant == null ? Icons.add : Icons.save),
                        SizedBox(width: 8),
                        Text(widget.tenant == null ? 'Add Tenant' : 'Update Tenant'),
                      ],
                    ),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _moveInDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _moveInDate) {
      setState(() {
        _moveInDate = picked;
      });
    }
  }

  Future<void> _saveTenant() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        final tenant = Tenant(
          id: widget.tenant?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          roomNumber: _roomController.text.trim(),
          baseRent: double.parse(_rentController.text),
          moveInDate: _moveInDate,
          billingDate: _moveInDate.day,
          currentRent: _calculateCurrentRent(),
          status: 'active',
          lastElectricityReading: widget.tenant?.lastElectricityReading,
          pendingAmount: widget.tenant?.pendingAmount,
        );

        final provider = Provider.of<TenantProvider>(context, listen: false);
        if (widget.tenant == null) {
          await provider.addTenant(tenant);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Tenant added successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          await provider.updateTenant(tenant);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Tenant updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
        Navigator.of(context).pop();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving tenant: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  double _calculateCurrentRent() {
    final baseRent = double.parse(_rentController.text);
    final yearsLived = DateTime.now().difference(_moveInDate).inDays / 365;
    final increases = (yearsLived.floor() > 0) ? yearsLived.floor() : 0;
    
    // 10% increase per year
    return baseRent * (1 + (0.10 * increases));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _roomController.dispose();
    _rentController.dispose();
    super.dispose();
  }
}