<?php

use Illuminate\Support\Facades\Route;
use Pterodactyl\Http\Controllers\MaintenanceController;
use Pterodactyl\Http\Controllers\MaintenanceAdminController;

/*
|--------------------------------------------------------------------------
| Maintenance routes (pterodactyl-theme)
|--------------------------------------------------------------------------
|
| Loaded inside the "web" middleware group from RouteServiceProvider.
| The MaintenanceLock middleware exempts these paths so the page and the
| settings screen stay reachable while the panel is locked.
|
*/

Route::get('/maintenance', MaintenanceController::class)->name('maintenance.show');

Route::get('/maintenance/admin', [MaintenanceAdminController::class, 'index'])
    ->name('maintenance.admin');

Route::post('/maintenance/admin', [MaintenanceAdminController::class, 'update'])
    ->name('maintenance.admin.update');

Route::post('/maintenance/admin/toggle', [MaintenanceAdminController::class, 'toggle'])
    ->name('maintenance.admin.toggle');
