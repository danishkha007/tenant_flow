import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tenant_provider.dart';
import '../models/tenant.dart';
import 'add_tenant_screen.dart';
import 'templates/templates.dart';

class TenantsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tenants'),
        actions: [
          IconButtonCustom(
            icon: Icons.add,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => AddTenantScreen()),
              );
            },
            tooltip: 'Add Tenant',
          ),
        ],
      ),
      body: Consumer<TenantProvider>(
        builder: (context, tenantProvider, child) {
          if (tenantProvider.tenants.isEmpty) {
            return EmptyState(
              icon: Icons.people_outline,
              title: 'No tenants added yet',
              subtitle: 'Add tenants to start managing rent and bills',
              buttonText: 'Add Tenant',
              onButtonPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => AddTenantScreen()),
                );
              },
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tenantProvider.tenants.length,
            itemBuilder: (context, index) {
              final tenant = tenantProvider.tenants[index];
              return TenantCard(
                name: tenant.name,
                roomNumber: tenant.roomNumber,
                phone: tenant.phone,
                currentRent: tenant.currentRent,
                billingDate: tenant.billingDate,
                pendingAmount: tenant.pendingAmount,
                trailing: PopupMenuButton<String>(
                  onSelected: (String value) {
                    if (value == 'edit') {
                      _navigateToEditTenant(context, tenant);
                    } else if (value == 'delete') {
                      _showDeleteDialog(context, tenant, tenantProvider);
                    }
                  },
                  itemBuilder: (BuildContext context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _navigateToEditTenant(BuildContext context, Tenant tenant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddTenantScreen(tenant: tenant),
      ),
    );
  }

  void _showDeleteDialog(
      BuildContext context,
      Tenant tenant,
      TenantProvider provider,
      ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Tenant'),
        content: Text(
          'Are you sure you want to delete ${tenant.name}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.deleteTenant(tenant.id);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${tenant.name} deleted successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}