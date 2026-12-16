import { Body, Controller, Get, Headers, Post, Req } from '@nestjs/common';
import { FinanceService } from './finance.service';
import { PrismaService } from '../prisma/prisma.service';
import { RequirePermission } from '../auth/permissions.decorator';
import { CreateInvoiceDto, RecordPaymentDto } from '../common/dto/mutation.dto';

@Controller('finance')
export class FinanceController {
  constructor(
    private readonly finance: FinanceService,
    private readonly prisma: PrismaService,
  ) {}

  @RequirePermission('REVENUE_LIHAT', 'COST_LIHAT')
  @Get('invoices')
  async list(@Headers('x-company-id') companyHeader?: string) {
    const companyId = await this.prisma.resolveCompanyId(companyHeader);
    return this.finance.listInvoices(companyId);
  }

  @RequirePermission('REVENUE_BUAT', 'COST_BUAT')
  @Post('invoices')
  async create(
    @Headers('x-company-id') companyHeader: string | undefined,
    @Body() body: CreateInvoiceDto,
    @Req() req: { user: { sub: string } },
  ) {
    const companyId = await this.prisma.resolveCompanyId(companyHeader);
    const actor = await this.prisma.resolveActor(req.user.sub);
    return this.finance.createInvoice(companyId, body, actor);
  }

  @RequirePermission('REVENUE_UBAH', 'COST_UBAH')
  @Post('payments')
  async recordPayment(
    @Headers('x-company-id') companyHeader: string | undefined,
    @Body() body: RecordPaymentDto,
    @Req() req: { user: { sub: string } },
  ) {
    const companyId = await this.prisma.resolveCompanyId(companyHeader);
    const actor = await this.prisma.resolveActor(req.user.sub);
    return this.finance.recordPayment(companyId, body.invoiceNo, Number(body.addJt), actor);
  }
}
