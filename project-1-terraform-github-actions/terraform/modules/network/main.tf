
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  # The project intentionally uses the first two available AZs in the region.
  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  subnet_definitions = {
    public-a = {
      cidr = "10.20.0.0/24"
      az   = local.azs[0]
      tier = "public"
    }

    public-b = {
      cidr = "10.20.1.0/24"
      az   = local.azs[1]
      tier = "public"
    }

    private-app-a = {
      cidr = "10.20.16.0/20"
      az   = local.azs[0]
      tier = "private-app"
    }

    private-app-b = {
      cidr = "10.20.32.0/20"
      az   = local.azs[1]
      tier = "private-app"
    }

    private-db-a = {
      cidr = "10.20.48.0/24"
      az   = local.azs[0]
      tier = "private-db"
    }

    private-db-b = {
      cidr = "10.20.49.0/24"
      az   = local.azs[1]
      tier = "private-db"
    }
  }

  subnet_tags = {
    for key, subnet in local.subnet_definitions : key => merge(
      var.tags,
      {
        Name = "${var.project_name}-${key}"
        Tier = subnet.tier
      },
      contains(
        ["public-a", "public-b", "private-app-a", "private-app-b"],
        key
        ) ? {
        "kubernetes.io/cluster/${var.cluster_name}" = "shared"
      } : {},
      subnet.tier == "public" ? {
        "kubernetes.io/role/elb" = "1"
      } : {},
      subnet.tier == "private-app" ? {
        "kubernetes.io/role/internal-elb" = "1"
      } : {}
    )
  }
}

# ---------------------------------------------------------
# VPC
# ---------------------------------------------------------

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, {
    Name = "${var.project_name}-vpc"
  })
}

# ---------------------------------------------------------
# INTERNET GATEWAY
# ---------------------------------------------------------

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.project_name}-igw"
  })
}

# ---------------------------------------------------------
# SUBNETS
# ---------------------------------------------------------

resource "aws_subnet" "this" {
  for_each = local.subnet_definitions

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = each.value.tier == "public"

  tags = local.subnet_tags[each.key]
}

# ---------------------------------------------------------
# NAT GATEWAY AND ELASTIC IP
# Single NAT Gateway for cost optimization.
# Both private application subnets use this NAT Gateway.
# ---------------------------------------------------------

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.project_name}-nat-eip"
  })
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.this["public-a"].id

  depends_on = [
    aws_internet_gateway.this
  ]

  tags = merge(var.tags, {
    Name = "${var.project_name}-nat"
  })
}

# ---------------------------------------------------------
# PUBLIC ROUTE TABLE
# ---------------------------------------------------------

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(var.tags, {
    Name = "${var.project_name}-public-rt"
  })
}

# ---------------------------------------------------------
# PRIVATE APPLICATION ROUTE TABLE
# Uses the single NAT Gateway in AZ-A.
# ---------------------------------------------------------

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = merge(var.tags, {
    Name = "${var.project_name}-private-rt"
  })
}

# ---------------------------------------------------------
# PRIVATE DATABASE ROUTE TABLE
# No default internet route.
# ---------------------------------------------------------

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.project_name}-database-rt"
  })
}

# ---------------------------------------------------------
# PUBLIC SUBNET ROUTE TABLE ASSOCIATIONS
# ---------------------------------------------------------

resource "aws_route_table_association" "public" {
  for_each = {
    for key, subnet in local.subnet_definitions : key => subnet
    if subnet.tier == "public"
  }

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.public.id
}

# ---------------------------------------------------------
# PRIVATE APPLICATION SUBNET ROUTE TABLE ASSOCIATIONS
# ---------------------------------------------------------

resource "aws_route_table_association" "private" {
  for_each = {
    for key, subnet in local.subnet_definitions : key => subnet
    if subnet.tier == "private-app"
  }

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.private.id
}

# ---------------------------------------------------------
# PRIVATE DATABASE SUBNET ROUTE TABLE ASSOCIATIONS
# ---------------------------------------------------------

resource "aws_route_table_association" "database" {
  for_each = {
    for key, subnet in local.subnet_definitions : key => subnet
    if subnet.tier == "private-db"
  }

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.database.id
}
