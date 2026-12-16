import {
  BadRequestException,
  Body,
  Controller,
  Get,
  Post,
  Req,
  UnauthorizedException,
} from '@nestjs/common';
import { AuthService } from './auth.service';
import { Public } from './public.decorator';
import { PrismaService } from '../prisma/prisma.service';
import { ActivateUserDto, ConfirmPasswordResetDto, RefreshTokenDto, RequestPasswordResetDto } from '../common/dto/mutation.dto';

@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly prisma: PrismaService,
  ) {}

  @Public()
  @Post('login')
  async login(@Body() body: { email?: string; password?: string }) {
    if (!body.email?.trim() || !body.password) {
      throw new BadRequestException('Email dan kata sandi wajib diisi.');
    }
    return this.auth.login(body.email.trim(), body.password);
  }

  @Public()
  @Post('activate')
  activate(@Body() body: ActivateUserDto) {
    return this.auth.activateUser(body.email, body.token, body.password);
  }

  @Public()
  @Post('password-reset/request')
  requestReset(@Body() body: RequestPasswordResetDto) {
    return this.auth.requestPasswordReset(body.email);
  }

  @Public()
  @Post('password-reset/confirm')
  confirmReset(@Body() body: ConfirmPasswordResetDto) {
    return this.auth.confirmPasswordReset(body.email, body.token, body.password);
  }

  @Public()
  @Post('refresh')
  refresh(@Body() body: RefreshTokenDto) {
    return this.auth.refresh(body.refreshToken);
  }

  @Get('me')
  async me(@Req() req: { user: { sub: string; companyId: string } }) {
    const user = await this.prisma.user.findUnique({
      where: { id: req.user.sub },
      include: { role: true, company: true },
    });

    if (!user || user.companyId !== req.user.companyId) {
      throw new UnauthorizedException('Sesi pengguna tidak valid.');
    }

    return {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role.name,
      company: user.company,
    };
  }
}
