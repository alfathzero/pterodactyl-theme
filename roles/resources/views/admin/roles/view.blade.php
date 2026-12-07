@extends('layouts.admin')

@section('title')
    Role: {{ $role->name }}
@endsection

@section('content-header')
    <h1>{{ $role->name }}<small>Level {{ $role->level }}</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li><a href="{{ route('admin.roles') }}">Roles</a></li>
        <li class="active">{{ $role->name }}</li>
    </ol>
@endsection

@section('content')
<div class="row">
    <div class="col-md-12">
        <div class="box {{ $role->isSystem() ? 'box-info' : 'box-primary' }}">
            <div class="box-header with-border">
                <h3 class="box-title">Informasi Role</h3>
            </div>
            <form action="{{ route('admin.roles.view', $role->id) }}" method="POST">
                {{ csrf_field() }}
                {{ method_field('PATCH') }}
                <div class="box-body">
                    <div class="form-group">
                        <label class="control-label">Nama Role</label>
                        <input type="text" name="name" class="form-control" value="{{ $role->name }}"
                            {{ ($role->isSystem() || !$actor->isMainAdmin()) ? 'disabled' : '' }}>
                    </div>
                    <div class="form-group">
                        <label class="control-label">Level Akses</label>
                        <input type="number" name="level" class="form-control" value="{{ $role->level }}"
                            {{ ($role->isSystem() || !$actor->isMainAdmin()) ? 'disabled' : '' }}>
                    </div>
                    <p class="text-muted">
                        Role default terkunci. Hanya Admin Utama yang bisa membuat, mengubah, atau menghapus role custom.
                    </p>
                </div>
                @if(!$role->isSystem() && $actor->isMainAdmin())
                    <div class="box-footer">
                        <button type="submit" class="btn btn-primary">Simpan Perubahan</button>
                        <button type="button" class="btn btn-danger pull-right" data-toggle="modal" data-target="#deleteRoleModal">Hapus Role</button>
                    </div>
                @endif
            </form>
        </div>
    </div>
</div>

<div class="row">
    <div class="col-xs-12">
        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title">Anggota ({{ $users->total() }})</h3>
                @php
                    $canAssign = $actor->isMainAdmin() || $role->level < $actor->panelRoleLevel();
                @endphp
                @if($canAssign)
                    <div class="box-tools">
                        <button type="button" class="btn btn-sm btn-success" data-toggle="modal" data-target="#addMemberModal">
                            <i class="fa fa-user-plus"></i> Tambah Anggota
                        </button>
                    </div>
                @endif
            </div>
            <div class="box-body table-responsive no-padding">
                <table class="table table-hover">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Username</th>
                            <th>Email</th>
                            <th>Dibuat Oleh</th>
                            <th></th>
                        </tr>
                    </thead>
                    <tbody>
                        @forelse($users as $member)
                            <tr>
                                <td><code>{{ $member->id }}</code></td>
                                <td>{{ $member->username }}</td>
                                <td>{{ $member->email }}</td>
                                <td>
                                    @if($member->creator)
                                        {{ $member->creator->username }}
                                    @else
                                        <span class="text-muted">-</span>
                                    @endif
                                </td>
                                <td class="text-right">
                                    @if($canAssign)
                                        <form action="{{ route('admin.roles.remove', ['role' => $role->id, 'user' => $member->id]) }}" method="POST">
                                            {{ csrf_field() }}
                                            {{ method_field('DELETE') }}
                                            <button type="submit" class="btn btn-xs btn-danger">Keluarkan</button>
                                        </form>
                                    @endif
                                </td>
                            </tr>
                        @empty
                            <tr><td colspan="5" class="text-center text-muted">Belum ada anggota.</td></tr>
                        @endforelse
                    </tbody>
                </table>
            </div>
            @if($users->hasPages())
                <div class="box-footer with-border">
                    <div class="col-md-12 text-center">{!! $users->render() !!}</div>
                </div>
            @endif
        </div>
    </div>
</div>

@if($canAssign)
<div class="modal fade" id="addMemberModal" tabindex="-1" role="dialog">
    <div class="modal-dialog" role="document">
        <div class="modal-content">
            <div class="modal-header">
                <button type="button" class="close" data-dismiss="modal">&times;</button>
                <h4 class="modal-title">Tambahkan Anggota</h4>
            </div>
            <form action="{{ route('admin.roles.assign', $role->id) }}" method="POST">
                {{ csrf_field() }}
                <div class="modal-body">
                    <div class="form-group">
                        <label for="user_id_input" class="control-label">User ID</label>
                        <input type="number" id="user_id_input" name="user_id" class="form-control"
                            placeholder="Masukkan ID user yang Anda kelola..." autocomplete="off" required>
                    </div>
                    <p class="text-muted">
                        Isolasi aktif: Anda hanya bisa menambahkan user yang ada di lingkup akun Anda.
                        @if(!$actor->isMainAdmin())
                            Role yang bisa Anda berikan: Level di bawah {{ $actor->panelRoleLevel() }}.
                        @endif
                    </p>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-default" data-dismiss="modal">Batal</button>
                    <button type="submit" class="btn btn-success">Tambahkan</button>
                </div>
            </form>
        </div>
    </div>
</div>
@endif

@if(!$role->isSystem() && $actor->isMainAdmin())
<div class="modal fade" id="deleteRoleModal" tabindex="-1" role="dialog">
    <div class="modal-dialog" role="document">
        <div class="modal-content">
            <div class="modal-header">
                <button type="button" class="close" data-dismiss="modal">&times;</button>
                <h4 class="modal-title">Hapus Role</h4>
            </div>
            <div class="modal-body">
                @if($users->total() > 0)
                    <p>Role ini masih punya <strong>{{ $users->total() }} anggota</strong>. Keluarkan dulu sebelum dihapus.</p>
                @else
                    <p>Role <strong>{{ $role->name }}</strong> akan dihapus permanen.</p>
                    <form action="{{ route('admin.roles.delete', $role->id) }}" method="POST">
                        {{ csrf_field() }}
                        {{ method_field('DELETE') }}
                        <button type="submit" class="btn btn-danger">Ya, Hapus</button>
                    </form>
                @endif
            </div>
        </div>
    </div>
</div>
@endif
@endsection
