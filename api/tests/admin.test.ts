import request from 'supertest';
import mongoose from 'mongoose';
import Ticket from '../src/features/tickets/ticket.model.js';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { User } from '../src/features/auth/user.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser, signAccess } from './helpers/db.js';

let app;
const bearer = (user) => ({ Authorization: `Bearer ${signAccess(user.id)}` });
const make = (role) => createUser({ name: `Test ${role}`, email: `${role}@example.test`, password: 'motdepasse', role });
beforeAll(async () => { await connectTestDb(); app = createApp(); });
afterEach(clearTestDb);
afterAll(closeTestDb);

describe('Administration des comptes', () => {
  it('ne crée jamais un administrateur par inscription publique', async () => {
    const result = await request(app).post('/api/v1/auth/register').send({
      name: 'Nouvelle personne', email: 'new@example.test', password: 'motdepasse', role: 'admin',
    });
    expect(result.status).toBe(201);
    expect(result.body.data.user.role).toBe('reporter');
    expect(await User.countDocuments({ role: 'admin' })).toBe(0);
  });
  it('seul un admin crée un responsable et son mot de passe temporaire est utilisable', async () => {
    const [admin, manager, reporter, technician] = await Promise.all(['admin', 'manager', 'reporter', 'technician'].map(make));
    for (const actor of [manager, reporter, technician]) {
      const denied = await request(app).post('/api/v1/users/managers').set(bearer(actor)).send({ name: 'Un responsable', email: 'created@example.test' });
      expect(denied.status).toBe(403);
    }
    const result = await request(app).post('/api/v1/users/managers').set(bearer(admin)).send({ name: 'Un responsable', email: ' CREATED@example.test ', role: 'admin' });
    expect(result.status).toBe(201);
    expect(result.body.data).toMatchObject({ role: 'manager', email: 'created@example.test' });
    expect(result.body.data.temporaryPassword.length).toBeGreaterThan(12);
    const login = await request(app).post('/api/v1/auth/login').send({ email: 'created@example.test', password: result.body.data.temporaryPassword });
    expect(login.status).toBe(200);
    expect(login.body.data.user.role).toBe('manager');
    const list = await request(app).get('/api/v1/users').set(bearer(admin));
    expect(list.status).toBe(200);
    expect(JSON.stringify(list.body)).not.toContain(result.body.data.temporaryPassword);
    expect(list.body.data.some((u) => u.role === 'manager')).toBe(true);
    expect(list.body.data.some((u) => u.role === 'admin')).toBe(false);
  });

  it('admin et manager créent les techniciens, pas les autres rôles', async () => {
    const [admin, manager, reporter] = await Promise.all(['admin', 'manager', 'reporter'].map(make));
    for (const [actor, email] of [[admin, 'a@example.test'], [manager, 'm@example.test']]) {
      const result = await request(app).post('/api/v1/technicians').set(bearer(actor)).send({ name: 'Un technicien', email, specialties: ['Général'] });
      expect(result.status).toBe(201);
      expect(result.body.data.role).toBe('technician');
      expect(result.body.data.temporaryPassword).toBeTruthy();
    }
    const users = await request(app).get('/api/v1/users').set(bearer(admin));
    const technicians = await request(app).get('/api/v1/technicians').set(bearer(admin));
    for (const email of ['a@example.test', 'm@example.test']) {
      expect(users.body.data.some((u) => u.email === email && u.role === 'technician')).toBe(true);
      expect(technicians.body.data.some((u) => u.email === email)).toBe(true);
    }
    expect((await request(app).post('/api/v1/technicians').set(bearer(reporter)).send({ name: 'Un technicien', email: 'r@example.test', specialties: ['Général'] })).status).toBe(403);
  });

  it('réserve la promotion responsable à l’admin et interdit toute modification d’un admin', async () => {
    const [admin, manager, reporter] = await Promise.all(['admin', 'manager', 'reporter'].map(make));
    const role = (who, target, value) => request(app).post(`/api/v1/users/${target.id}/role`).set(bearer(who)).send({ role: value });
    expect((await role(manager, reporter, 'manager')).status).toBe(403);
    expect((await role(manager, manager, 'reporter')).status).toBe(403);
    expect((await role(manager, admin, 'reporter')).status).toBe(403);
    expect((await role(admin, admin, 'reporter')).status).toBe(403);
    expect((await role(admin, reporter, 'admin')).status).toBe(422);
    expect((await role(admin, reporter, 'manager')).status).toBe(200);
    expect((await User.findById(reporter.id)).role).toBe('manager');
  });

  it('donne à l’admin accès aux tickets et statistiques et conserve son profil', async () => {
    const admin = await make('admin');
    expect((await request(app).get('/api/v1/tickets').set(bearer(admin))).status).toBe(200);
    expect((await request(app).get('/api/v1/stats').set(bearer(admin))).status).toBe(200);
    const profile = await request(app).patch('/api/v1/users/me').set(bearer(admin)).send({ name: 'Admin actualisé' });
    expect(profile.status).toBe(200);
    expect(profile.body.data.role).toBe('admin');
  });
  it('crée, modifie puis désactive un compte avec contrôle des permissions', async () => {
    const [admin, manager] = await Promise.all(['admin', 'manager'].map(make));
    const input = { name:'Technicien Test', email:'tech-created@example.test', password:'secret-test-123', role:'technician' };
    expect((await request(app).post('/api/v1/users/provision').set(bearer(manager)).send(input)).status).toBe(403);
    expect((await request(app).post('/api/v1/users/provision').set(bearer(admin)).send({...input, role:'admin'})).status).toBe(422);
    const created = await request(app).post('/api/v1/users/provision').set(bearer(admin)).send(input);
    expect(created.status).toBe(201);
    const id = created.body.data.id;
    expect(JSON.stringify(created.body)).not.toContain(input.password);
    const login = await request(app).post('/api/v1/auth/login').send({email:input.email,password:input.password});
    expect(login.status).toBe(200);
    const edit = {name:'Technicien Modifié',email:'change@example.test',newPassword:'new-secret-123'};
    expect((await request(app).patch(`/api/v1/users/${id}`).set(bearer(manager)).send(edit)).status).toBe(403);
    expect((await request(app).patch(`/api/v1/users/${admin.id}`).set(bearer(admin)).send(edit)).status).toBe(403);
    expect((await request(app).patch(`/api/v1/users/${id}`).set(bearer(admin)).send(edit)).status).toBe(200);
    expect((await request(app).post('/api/v1/auth/login').send({email:edit.email,password:edit.newPassword})).status).toBe(200);
    expect((await request(app).delete(`/api/v1/users/${id}`).set(bearer(admin))).status).toBe(204);
    expect((await request(app).get('/api/v1/auth/me').set('Authorization', `Bearer ${login.body.data.accessToken}`)).status).toBe(401);
    expect((await request(app).post('/api/v1/auth/login').send({email:edit.email,password:edit.newPassword})).status).toBe(401);
    expect((await request(app).get('/api/v1/users').set(bearer(admin))).body.data.some(u => u.id === id)).toBe(false);
    expect(await User.findById(id)).not.toBeNull();
    expect((await request(app).delete(`/api/v1/users/${admin.id}`).set(bearer(admin))).status).toBe(403);
  });

  it('refuse la désactivation d’un technicien avec une mission active', async () => {
    const [admin, tech, reporter] = await Promise.all(['admin', 'technician', 'reporter'].map(make));
    const ticket = await Ticket.create({title:'Panne de test', category:new mongoose.Types.ObjectId(), place:new mongoose.Types.ObjectId(), reporter:reporter.id, technician:tech.id, status:'assigned'});
    expect((await request(app).delete(`/api/v1/users/${tech.id}`).set(bearer(admin))).status).toBe(409);
    expect((await User.findById(tech.id)).disabled).toBe(false);
    ticket.status = 'closed'; await ticket.save();
    expect((await request(app).delete(`/api/v1/users/${tech.id}`).set(bearer(admin))).status).toBe(204);
    expect(await Ticket.findById(ticket.id)).not.toBeNull();
  });

});
