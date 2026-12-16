import { Injectable, UnauthorizedException, BadRequestException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../prisma/prisma.service';
import { createHash, randomBytes } from 'crypto';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
  ) {}

  async login(email: string, password?: string) {
    const user = await this.prisma.user.findUnique({
      where: { email: email.trim().toLowerCase() },
      include: {
        role: {
          include: {
            rolePermissions: { include: { permission: true } },
          },
        },
        company: true,
      },
    });

    if (!user || !user.isActive) {
      throw new UnauthorizedException('Email atau kata sandi tidak valid.');
    }

    if (password) {
      const valid = await bcrypt.compare(password, user.passwordHash);
      if (!valid) {
        throw new UnauthorizedException('Email atau kata sandi tidak valid.');
      }
    }

    await this.prisma.auditLog.create({
      data: {
        companyId: user.companyId,
        userId: user.id,
        actorName: user.name,
        actorRole: user.role.name,
        entity: 'AUTH',
        action: 'Login ke sistem',
        target: user.email,
      },
    });

    const payload = {
      sub: user.id,
      email: user.email,
      companyId: user.companyId,
      role: user.role.name,
    };

    return {
      accessToken: await this.jwt.signAsync(payload, { expiresIn: '15m' }),
      refreshToken: await this.jwt.signAsync({ ...payload, type: 'refresh' }, { expiresIn: '30d' }),
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role.name,
        branchName: user.branchName,
        company: {
          id: user.company.id,
          name: user.company.name,
          npwp: user.company.npwp,
          baseCurrency: user.company.baseCurrency,
          ppnPct: user.company.ppnPct,
        },
        permissions: user.role.rolePermissions.map((rp) => rp.permission.code),
      },
    };
  }

  async validateUser(email: string, password: string) {
    const user = await this.prisma.user.findUnique({
      where: { email },
    });

    if (!user) {
      throw new UnauthorizedException('Email atau kata sandi tidak valid.');
    }

    const isPasswordValid = await bcrypt.compare(password, user.passwordHash);
    if (!isPasswordValid) {
      throw new UnauthorizedException('Email atau kata sandi tidak valid.');
    }

    return user;
  }

  async register(
    email: string,
    password: string,
    name: string,
    companyData: any,
  ) {
    const hashedPassword = await bcrypt.hash(password, 10);

    const user = await this.prisma.user.create({
      data: {
        email: email.trim().toLowerCase(),
        passwordHash: hashedPassword,
        name,
        role: {
          connect: { id: companyData.roleId },
        },
        company: {
          connectOrCreate: {
            where: { id: companyData.id },
            create: {
              name: companyData.name,
              npwp: companyData.npwp,
              baseCurrency: companyData.baseCurrency,
              ppnPct: companyData.ppnPct,
            },
          },
        },
      },
      include: {
        role: true,
        company: true,
      },
    });

    return user;
  }

  private tokenHash(token: string) {
    return createHash('sha256').update(token).digest('hex');
  }

  async activateUser(email: string, token: string, password: string) {
    if (password.length < 8) {
      throw new BadRequestException('Kata sandi minimal 8 karakter.');
    }
    const [user] = await this.prisma.$queryRaw<Array<{
      id: string;
      email: string;
      activationTokenHash: string | null;
      activationExpiresAt: Date | null;
    }>>`
      SELECT id, email, activation_token_hash AS "activationTokenHash",
             activation_expires_at AS "activationExpiresAt"
      FROM users
      WHERE email = ${email.trim().toLowerCase()}
      LIMIT 1
    `;
    if (!user || !user.activationTokenHash || !user.activationExpiresAt) {
      throw new BadRequestException('Kode aktivasi tidak valid atau sudah digunakan.');
    }
    if (user.activationExpiresAt < new Date()) {
      throw new BadRequestException('Kode aktivasi sudah kedaluwarsa.');
    }
    if (user.activationTokenHash !== this.tokenHash(token)) {
      throw new BadRequestException('Kode aktivasi tidak valid.');
    }

    await this.prisma.$executeRaw`
      UPDATE users
      SET password_hash = ${await bcrypt.hash(password, 10)},
          is_active = true,
          activation_token_hash = NULL,
          activation_expires_at = NULL
      WHERE id = ${user.id}::uuid
    `;
    return { activated: true, email: user.email };
  }

  async requestPasswordReset(email: string) {
    const normalized = email.trim().toLowerCase();
    const [user] = await this.prisma.$queryRaw<Array<{ id: string; isActive: boolean }>>`
      SELECT id, is_active AS "isActive"
      FROM users
      WHERE email = ${normalized}
      LIMIT 1
    `;
    if (user?.isActive) {
      const token = randomBytes(32).toString('hex');
      await this.prisma.$executeRaw`
        UPDATE users
        SET reset_token_hash = ${this.tokenHash(token)},
            reset_expires_at = ${new Date(Date.now() + 30 * 60 * 1000)}
        WHERE id = ${user.id}::uuid
      `;
      return { requested: true, resetToken: token };
    }
    return { requested: true };
  }

  async confirmPasswordReset(email: string, token: string, password: string) {
    if (password.length < 8) {
      throw new BadRequestException('Kata sandi minimal 8 karakter.');
    }
    const [user] = await this.prisma.$queryRaw<Array<{
      id: string;
      resetTokenHash: string | null;
      resetExpiresAt: Date | null;
    }>>`
      SELECT id, reset_token_hash AS "resetTokenHash",
             reset_expires_at AS "resetExpiresAt"
      FROM users
      WHERE email = ${email.trim().toLowerCase()}
      LIMIT 1
    `;
    if (!user || !user.resetTokenHash || !user.resetExpiresAt) {
      throw new BadRequestException('Kode reset tidak valid atau sudah digunakan.');
    }
    if (user.resetExpiresAt < new Date()) {
      throw new BadRequestException('Kode reset sudah kedaluwarsa.');
    }
    if (user.resetTokenHash !== this.tokenHash(token)) {
      throw new BadRequestException('Kode reset tidak valid.');
    }

    await this.prisma.$executeRaw`
      UPDATE users
      SET password_hash = ${await bcrypt.hash(password, 10)},
          reset_token_hash = NULL,
          reset_expires_at = NULL
      WHERE id = ${user.id}::uuid
    `;
    return { reset: true };
  }

  async refresh(refreshToken: string) {
    let payload: any;
    try {
      payload = await this.jwt.verifyAsync(refreshToken);
    } catch {
      throw new UnauthorizedException('Sesi tidak valid atau sudah kedaluwarsa.');
    }
    if (payload?.type !== 'refresh' || !payload.sub) {
      throw new UnauthorizedException('Refresh token tidak valid.');
    }
    const user = await this.prisma.user.findUnique({
      where: { id: payload.sub },
      include: { role: true, company: true },
    });
    if (!user?.isActive || user.companyId !== payload.companyId) {
      throw new UnauthorizedException('Sesi pengguna tidak valid.');
    }

    const accessPayload = {
      sub: user.id,
      email: user.email,
      companyId: user.companyId,
      role: user.role.name,
    };
    return {
      accessToken: await this.jwt.signAsync(accessPayload, { expiresIn: '15m' }),
      refreshToken: await this.jwt.signAsync({ ...accessPayload, type: 'refresh' }, { expiresIn: '30d' }),
    };
  }
}
