import { Body, Controller, Get, Headers, Param, Patch, Post, Query, Req } from '@nestjs/common';
import { ShipmentsService } from './shipments.service';
import { PrismaService } from '../prisma/prisma.service';
import { RequirePermission } from '../auth/permissions.decorator';
import { CreateShipmentDto, UpdateShipmentDto } from '../common/dto/mutation.dto';

@Controller('shipments')
export class ShipmentsController {
  constructor(
    private readonly shipments: ShipmentsService,
    private readonly prisma: PrismaService,
  ) {}

  @RequirePermission('SHIPMENT_LIHAT')
  @Get()
  async list(
    @Headers('x-company-id') companyHeader?: string,
    @Query('page') page?: string,
    @Query('pageSize') pageSize?: string,
    @Query('status') status?: string,
    @Query('search') search?: string,
  ) {
    const companyId = await this.prisma.resolveCompanyId(companyHeader);
    return this.shipments.findAll(companyId, {
      page: page ? Number(page) : 0,
      pageSize: pageSize ? Number(pageSize) : 20,
      status,
      search,
    });
  }

  @RequirePermission('SHIPMENT_LIHAT')
  @Get(':id/pnl')
  async getPnl(
    @Headers('x-company-id') companyHeader: string | undefined,
    @Param('id') id: string,
  ) {
    const companyId = await this.prisma.resolveCompanyId(companyHeader);
    return this.shipments.findOnePnl(companyId, id);
  }

  @RequirePermission('SHIPMENT_BUAT')
  @Post()
  async create(
    @Headers('x-company-id') companyHeader: string | undefined,
    @Body() body: CreateShipmentDto,
    @Req() req: { user: { sub: string } },
  ) {
    const companyId = await this.prisma.resolveCompanyId(companyHeader);
    const actor = await this.prisma.resolveActor(req.user.sub);
    return this.shipments.create(companyId, body, actor);
  }

  @RequirePermission('SHIPMENT_UBAH')
  @Patch(':id')
  async update(
    @Headers('x-company-id') companyHeader: string | undefined,
    @Param('id') id: string,
    @Body() body: UpdateShipmentDto,
    @Req() req: { user: { sub: string } },
  ) {
    const companyId = await this.prisma.resolveCompanyId(companyHeader);
    const actor = await this.prisma.resolveActor(req.user.sub);
    return this.shipments.update(companyId, id, body, actor);
  }
}
