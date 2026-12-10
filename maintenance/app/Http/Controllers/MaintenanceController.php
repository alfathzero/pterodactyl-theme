<?php

namespace Pterodactyl\Http\Controllers;

use Pterodactyl\Support\MaintenanceState;

class MaintenanceController extends Controller
{
    /**
     * Render the public maintenance screen.
     */
    public function __invoke()
    {
        $status = MaintenanceState::enabled() ? 503 : 200;

        return response()
            ->view('maintenance.index', MaintenanceState::viewData(), $status)
            ->header('X-Frame-Options', 'SAMEORIGIN');
    }
}
